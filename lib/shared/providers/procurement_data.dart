import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/action_key.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/dio_client.dart';
import '../../data/datasources/contracts.dart';
import '../../data/datasources/mock/mock_procurement_datasource.dart';
import '../../data/datasources/remote/api_procurement_datasource.dart';
import '../../data/models/enums.dart';
import '../../data/models/pickup.dart';
import '../services/weigh_outbox.dart';
import 'app_refresh_provider.dart';
import 'auth_provider.dart';
import 'farm_data.dart';

final procurementSourceProvider = Provider<ProcurementDataSource>(
  (ref) => AppConfig.useMockData
      ? MockProcurementDataSource()
      : ApiProcurementDataSource(ref.watch(dioClientProvider)),
);

/// Every pickup this person has to do with, the next day first. Weighings that
/// are still on the phone are already in it.
final SavedProvider<List<Pickup>> pickupsProvider = StateNotifierProvider(
  (ref) => savedNotifier(ref, (userId) async {
    final source = ref.read(procurementSourceProvider);
    final pickups = ref.read(userRoleProvider) == UserRole.farmer
        ? await source.listForFarmer()
        : await source.list();
    final waiting = await WeighOutbox(userId).all();
    return [
      for (final pickup in pickups)
        if (waiting[pickup.id] case final mine?
            when pickup.stage == PickupStage.planned)
          mine.refusal == null
              ? pickup.copyWith(
                  stage: PickupStage.weighed,
                  weighing: mine.weighing,
                  isUnsent: true,
                )
              : pickup.copyWith(refused: (mine.weighing, mine.refusal!))
        else
          pickup,
    ]..sort((a, b) => b.day.compareTo(a.day));
  }),
);

/// What a kg of each crop is worth today.
final SavedProvider<List<CropRate>> cropRatesProvider = StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) => ref.read(procurementSourceProvider).rates(),
  ),
);

final procurementProvider = Provider<Procurement>(Procurement.new);

/// The things people do with a pickup. All show at once and are put back if
/// the server says no.
class Procurement {
  Procurement(this._ref) {
    // The signal is back, or somebody pulled down to refresh.
    _ref.listen(appRefreshProvider, (_, __) => unawaited(sendWaiting()));
  }

  final Ref _ref;
  bool _sending = false;

  ProcurementDataSource get _source => _ref.read(procurementSourceProvider);

  WeighOutbox get _outbox =>
      WeighOutbox(_ref.read(currentUserProvider)?.id ?? '');

  Future<void> _change(
    String id,
    Pickup Function(Pickup pickup) to,
    Future<void> Function() send,
  ) =>
      _ref.read(pickupsProvider.notifier).change(
            apply: (pickups) => [
              for (final pickup in pickups)
                if (pickup.id == id) to(pickup) else pickup,
            ],
            send: send,
          );

  Future<Pickup> plan({
    required String farmId,
    required String crop,
    required DateTime day,
    required double expectedKg,
    required String note,
    required String actionKey,
  }) async {
    final pickup = await _source.plan(
      farmId: farmId,
      crop: crop,
      day: day,
      expectedKg: expectedKg,
      note: note,
      actionKey: actionKey,
    );
    await _ref.read(pickupsProvider.notifier).refresh();
    return pickup;
  }

  /// Keeps the weighing on the phone first, so neither a dead battery nor a
  /// missing signal loses it. True when the server has it already.
  Future<bool> weigh(String id, Weighing weighing) async {
    final key = newActionKey();
    await _outbox.add(id, WaitingWeighing(weighing, key));
    var sent = true;
    try {
      await _change(
        id,
        (p) => p.copyWith(
          stage: PickupStage.weighed,
          weighing: weighing,
          isUnsent: true,
        ),
        () async {
          try {
            await _source.weigh(id, weighing, actionKey: key);
            await _outbox.remove(id);
          } catch (e) {
            if (!isNetworkError(e) && !_isServerDown(e)) rethrow;
            sent = false;
          }
        },
      );
    } catch (_) {
      // The server read it and said no. The form is still open, and says why.
      await _outbox.remove(id);
      rethrow;
    }
    return sent;
  }

  /// Sends what is waiting. Quiet: the pickups say themselves what is unsent.
  Future<void> sendWaiting() async {
    if (_sending) return;
    _sending = true;
    try {
      final waiting = await _outbox.all();
      if (waiting.isEmpty) return;
      for (final MapEntry(key: id, value: it) in waiting.entries) {
        if (it.refusal != null) continue;
        try {
          await _source.weigh(id, it.weighing, actionKey: it.key);
          await _outbox.remove(id);
        } catch (e) {
          if (isNetworkError(e) || _isServerDown(e)) break;
          // Signed in again, or a moment later: not a word about the weighing.
          if (const {401, 408, 429}.contains(errorStatus(e))) break;
          await _outbox.add(
            id,
            WaitingWeighing(it.weighing, it.key, refusal: formatApiError(e)),
          );
        }
      }
      await _ref.read(pickupsProvider.notifier).refresh();
    } finally {
      _sending = false;
    }
  }

  Future<void> receive(String id, double kg) => _change(
        id,
        (p) => p.copyWith(
          stage: PickupStage.received,
          receivedKg: kg,
          receivedAt: DateTime.now(),
        ),
        () => _source.receive(id, kg),
      );

  Future<void> cancel(String id, String reason) => _change(
        id,
        (p) => p.copyWith(stage: PickupStage.cancelled, cancelReason: reason),
        () => _source.cancel(id, reason),
      );

  Future<void> pay(String id, String reference, String actionKey) => _change(
        id,
        (p) => p.copyWith(
          stage: PickupStage.paid,
          reference: reference,
          paidAt: DateTime.now(),
        ),
        () => _source.pay(id, reference, actionKey: actionKey),
      );

  Future<void> setRate(CropRate rate) =>
      _ref.read(cropRatesProvider.notifier).change(
            apply: (rates) => [
              for (final known in rates)
                if (known.crop == rate.crop) rate else known,
              if (!rates.any((known) => known.crop == rate.crop)) rate,
            ],
            send: () => _source.setRate(rate),
          );

  static bool _isServerDown(Object error) => (errorStatus(error) ?? 0) >= 500;
}
