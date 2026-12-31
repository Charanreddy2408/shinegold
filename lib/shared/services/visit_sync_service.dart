import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/action_key.dart';
import '../../core/network/api_exception.dart';
import '../../data/models/enums.dart';
import '../../data/models/pending_visit.dart';
import '../../data/models/visit.dart';
import '../../data/repositories/visit_repository.dart';
import '../providers/auth_provider.dart';
import '../providers/repository_providers.dart';
import 'offline_visit_store.dart';

/// Result of one sync pass over the offline visit queue.
class VisitSyncResult {
  const VisitSyncResult({
    this.synced = 0,
    this.failed = 0,
    this.remaining = 0,
    this.wentOffline = false,
  });

  final int synced;
  final int failed;
  final int remaining;

  /// True when the pass stopped early because the network dropped again.
  final bool wentOffline;
}

/// Replays offline-captured visits against the API in check-in order.
///
/// Each visit replays as: check-in -> form answers + media -> text note ->
/// submit. The server visit id is persisted after check-in, and every try sends
/// the same action key, so an interrupted sync resumes instead of starting a
/// second visit.
class VisitSyncService {
  VisitSyncService(this._ref);

  final Ref _ref;
  bool _syncing = false;

  OfflineVisitStore get _store => OfflineVisitStore.instance;
  VisitRepository get _visits => _ref.read(visitRepositoryProvider);

  Future<VisitSyncResult> sync() async {
    if (_syncing) return const VisitSyncResult();
    _syncing = true;
    try {
      return await _syncAll();
    } finally {
      _syncing = false;
    }
  }

  Future<VisitSyncResult> _syncAll() async {
    final pending = await _store.all();
    if (pending.isEmpty) return const VisitSyncResult();

    // Oldest first — the server allows one in-progress visit at a time.
    final ordered = [...pending]
      ..sort((a, b) => a.checkinAt.compareTo(b.checkinAt));

    var synced = 0;
    var failed = 0;

    for (final visit in ordered) {
      try {
        await _replay(visit);
        await _store.deleteMedia(visit.localId);
        await _store.remove(visit.localId);
        synced++;
      } on _OtherVisitOpen {
        continue;
      } catch (e) {
        if (isNetworkError(e)) {
          // Still offline — leave the queue untouched and stop.
          final left = (await _store.all()).length;
          return VisitSyncResult(
            synced: synced,
            failed: failed,
            remaining: left,
            wentOffline: true,
          );
        }
        failed++;
        // Read again: the check-in may have gone through before the failure.
        final latest = (await _store.all())
            .firstWhere((v) => v.localId == visit.localId, orElse: () => visit);
        await _store.update(
          latest.copyWith(
            attempts: visit.attempts + 1,
            lastError: formatApiError(e),
          ),
        );
        debugPrint('Visit sync failed for ${visit.localId}: $e');
      }
    }

    final remaining = (await _store.all()).length;
    return VisitSyncResult(
      synced: synced,
      failed: failed,
      remaining: remaining,
    );
  }

  /// The visit being filled in right now, which sync must never touch.
  String? visitOnScreen;

  /// Frees the one open visit the server allows. Returns false when that visit
  /// holds work: it is on screen, or saved here and still waiting to be sent.
  Future<bool> releaseOpenVisit(String userId) async {
    final open = await _visits.getOngoingVisit(userId);
    if (open == null) return true;
    if (open.id == visitOnScreen) return false;
    final waiting = await _store.all();
    if (waiting.any((v) => v.serverVisitId == open.id)) return false;
    await _visits.cancelVisit(open.id);
    return true;
  }

  Future<void> _replay(PendingVisit visit) async {
    final key = visit.localId.replaceFirst('local-', '');
    var onServer = visit.serverVisitId == null
        ? null
        : await _visits.getVisitById(visit.serverVisitId!);

    if (onServer == null || onServer.status == VisitStatus.cancelled) {
      onServer = await _checkIn(visit, key);
      if (onServer.status == VisitStatus.cancelled) {
        onServer = await _checkIn(visit, restartActionKey(key));
      }
      await _store.update(
        visit.copyWith(serverVisitId: onServer.id, clearError: true),
      );
    }

    // Sent last time, but the reply never reached the phone.
    if (onServer.status == VisitStatus.completed) return;

    await _visits.submitVisit(
      visitId: onServer.id,
      photos: visit.photoPaths,
      checkoutLat: visit.checkoutLat,
      checkoutLng: visit.checkoutLng,
      voiceNotePath: visit.voiceNotePath,
      textNote: visit.textNote,
      formAnswers: visit.formAnswers,
    );
  }

  Future<Visit> _checkIn(PendingVisit visit, String key) async {
    Future<Visit> start() => _visits.startVisit(
          farmId: visit.farmId,
          farmName: visit.farmName,
          executiveId: '',
          executiveName: '',
          latitude: visit.checkinLat,
          longitude: visit.checkinLng,
          actionKey: key,
        );
    try {
      return await start();
    } catch (e) {
      final user = _ref.read(currentUserProvider);
      if (errorStatus(e) != 409 || user == null) rethrow;
      if (!await releaseOpenVisit(user.id)) throw const _OtherVisitOpen();
      return start();
    }
  }
}

/// Another visit that holds work is open, so this one waits its turn.
class _OtherVisitOpen implements Exception {
  const _OtherVisitOpen();
}

final visitSyncServiceProvider = Provider<VisitSyncService>((ref) {
  return VisitSyncService(ref);
});
