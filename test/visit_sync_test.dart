import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/network/api_exception.dart';
import 'package:shine_gold/data/datasources/contracts.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/pending_visit.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/models/visit.dart';
import 'package:shine_gold/data/models/visit_form.dart';
import 'package:shine_gold/data/repositories/visit_repository.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/services/offline_visit_store.dart';
import 'package:shine_gold/shared/services/visit_sync_service.dart';

/// The server's visit rules: one open visit, and one visit per action key once
/// [knowsKeys] is on (the server running today does not know them yet).
class _Server implements VisitDataSource {
  _Server({required this.knowsKeys});

  final bool knowsKeys;
  final visits = <String, Visit>{};
  final keys = <String, String>{};

  /// Does the work, then loses the reply, once for each name listed.
  final loseReplyTo = <String>{};

  Iterable<Visit> get open =>
      visits.values.where((v) => v.status == VisitStatus.ongoing);
  int count(VisitStatus status) =>
      visits.values.where((v) => v.status == status).length;

  void _reply(String call, String path) {
    if (loseReplyTo.remove(call)) {
      throw DioException.connectionError(
        requestOptions: RequestOptions(path: path),
        reason: 'signal lost',
      );
    }
  }

  Visit add(String farm, [VisitStatus status = VisitStatus.ongoing]) {
    final visit = Visit(
      id: 'server-${visits.length + 1}',
      farmId: farm,
      farmName: farm,
      executiveId: 'me',
      executiveName: 'Me',
      startedAt: DateTime(2026, 12, 31),
      status: status,
    );
    return visits[visit.id] = visit;
  }

  @override
  Future<Visit> startVisit({
    required String farmId,
    required String farmName,
    required String executiveId,
    required String executiveName,
    required double latitude,
    required double longitude,
    String? actionKey,
  }) async {
    if (knowsKeys && keys[actionKey] != null) return visits[keys[actionKey]]!;
    if (open.isNotEmpty) throw ApiException('Already open', statusCode: 409);
    final visit = add(farmId);
    if (actionKey != null) keys[actionKey] = visit.id;
    _reply('start', '/visits/checkin');
    return visit;
  }

  @override
  Future<Visit> submitVisit({
    required String visitId,
    required List<String> photos,
    required double checkoutLat,
    required double checkoutLng,
    String? voiceNotePath,
    String? textNote,
    Map<String, String>? mcqAnswers,
    List<FormAnswerEntry>? formAnswers,
    FarmHealthStatus? condition,
  }) async {
    final visit = visits[visitId]!;
    if (visit.status != VisitStatus.ongoing) {
      throw ApiException('Visit is not in progress', statusCode: 400);
    }
    visits[visitId] = visit.copyWith(status: VisitStatus.completed);
    _reply('submit', '/visits/submit');
    return visits[visitId]!;
  }

  @override
  Future<Visit?> getVisitById(String visitId) async => visits[visitId];

  @override
  Future<Visit?> getOngoingVisit(String executiveId) async => open.firstOrNull;

  @override
  Future<void> cancelVisit(String visitId) async => visits[visitId] =
      visits[visitId]!.copyWith(status: VisitStatus.cancelled);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // Storage paths do not exist in tests; the queue then lives in memory.
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = OfflineVisitStore.instance;

  PendingVisit saved(String farm, {String? serverId, int hour = 9}) =>
      PendingVisit(
        localId: 'local-key-$farm',
        farmId: farm,
        farmName: farm,
        checkinLat: 13,
        checkinLng: 78,
        checkinAt: DateTime(2026, 12, 31, hour),
        checkoutLat: 13,
        checkoutLng: 78,
        checkoutAt: DateTime(2026, 12, 31, hour + 1),
        serverVisitId: serverId,
      );

  VisitSyncService serviceFor(_Server server) {
    final container = ProviderContainer(
      overrides: [
        visitRepositoryProvider.overrideWithValue(VisitRepository(server)),
        currentUserProvider.overrideWithValue(
          const User(
            id: 'me',
            name: 'Me',
            employeeId: 'EXEC001',
            role: UserRole.executive,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container.read(visitSyncServiceProvider);
  }

  tearDown(() async {
    for (final visit in await store.all()) {
      await store.remove(visit.localId);
    }
  });

  for (final knowsKeys in [true, false]) {
    group(knowsKeys ? 'server with keys' : 'server today', () {
      late _Server server;
      late VisitSyncService sync;
      setUp(() {
        server = _Server(knowsKeys: knowsKeys);
        sync = serviceFor(server);
      });

      test('lost start reply still ends as one finished visit', () async {
        await store.enqueue(saved('a'));
        server.loseReplyTo.add('start');
        expect((await sync.sync()).wentOffline, isTrue);
        expect((await sync.sync()).synced, 1);
        expect(server.count(VisitStatus.completed), 1);
        expect(server.open, isEmpty);
        if (knowsKeys) expect(server.visits, hasLength(1));
      });

      test('lost submit reply is not sent again or marked failed', () async {
        await store.enqueue(saved('a'));
        server.loseReplyTo.add('submit');
        expect((await sync.sync()).wentOffline, isTrue);
        final again = await sync.sync();
        expect((again.synced, again.failed, again.remaining), (1, 0, 0));
        expect(server.visits, hasLength(1));
      });

      test('never cancels the visit on screen', () async {
        final live = server.add('b');
        sync.visitOnScreen = live.id;
        await store.enqueue(saved('a'));
        final result = await sync.sync();
        expect((result.failed, result.remaining), (0, 1));
        expect(server.visits[live.id]!.status, VisitStatus.ongoing);

        await server.submitVisit(
          visitId: live.id,
          photos: const [],
          checkoutLat: 0,
          checkoutLng: 0,
        );
        sync.visitOnScreen = null;
        expect((await sync.sync()).synced, 1);
        expect(server.count(VisitStatus.completed), 2);
      });

      test('a new visit does not cancel one still being sent', () async {
        final half = server.add('a');
        await store.enqueue(saved('a', serverId: half.id));
        expect(await sync.releaseOpenVisit('me'), isFalse);
        expect(server.visits[half.id]!.status, VisitStatus.ongoing);
      });

      test('a forgotten visit nobody is using is cleared', () async {
        server.add('old');
        expect(await sync.releaseOpenVisit('me'), isTrue);
        expect(server.open, isEmpty);
      });

      test('a saved visit cancelled on the server is sent afresh', () async {
        final gone = server.add('a', VisitStatus.cancelled);
        server.keys['key-a'] = gone.id;
        await store.enqueue(saved('a', serverId: gone.id));
        expect((await sync.sync()).synced, 1);
        expect(server.count(VisitStatus.completed), 1);
      });

      test('several saved visits all arrive', () async {
        await store.enqueue(saved('b', hour: 11));
        await store.enqueue(saved('a'));
        expect((await sync.sync()).synced, 2);
        expect(server.count(VisitStatus.completed), 2);
        expect(server.count(VisitStatus.cancelled), 0);
      });
    });
  }
}
