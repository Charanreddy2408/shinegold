import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_farm_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/farm.dart';
import 'package:shine_gold/data/models/visit_form.dart';
import 'package:shine_gold/data/repositories/farm_repository.dart';
import 'package:shine_gold/features/executive/farms/farm_invitations_screen.dart';
import 'package:shine_gold/features/executive/farms/farms_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/farm_data.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';
import 'package:shine_gold/shared/utils/farm_filters.dart';
import 'package:shine_gold/shared/widgets/farm_card.dart';

final _now = DateTime.now();

Farm _farm(
  String name, {
  FarmVisitStatus status = FarmVisitStatus.pending,
  double? km,
  DateTime? last,
  DateTime? next,
  DateTime? harvest,
  String farmer = 'Ravi',
  String mobile = '+91 99887 76655',
}) =>
    Farm(
      id: name,
      name: name,
      location: 'Nashik',
      latitude: 0,
      longitude: 0,
      crop: 'Jackfruit',
      harvestDate: harvest ?? Farm.unsetHarvestDate,
      harvestType: '',
      totalAcres: 12.5,
      assignedExecutiveId: 'e',
      assignedExecutiveName: 'E',
      farmer: Farmer(id: 'f', name: farmer, mobile: mobile),
      status: status,
      distanceKm: km,
      lastVisited: last,
      nextVisitAvailableAt: next,
    );

class _Repository extends FarmRepository {
  _Repository(this.answer) : super(MockFarmDataSource());

  final Completer<void> answer;

  @override
  Future<void> acceptFarmInvitation(String farmId) => answer.future;
}

void main() {
  group('list', () {
    final visited = _farm(
      'Visited',
      status: FarmVisitStatus.visited,
      last: _now.subtract(const Duration(days: 2)),
      next: _now.add(const Duration(days: 28)),
      km: 3,
    );
    final farms = [
      _farm('Zebra', km: 1, harvest: _now.add(const Duration(days: 3))),
      _farm('apple', km: 9),
      _farm('Nowhere'),
      visited,
      _farm('Reaped', status: FarmVisitStatus.harvested, km: 4),
    ];
    List<String> names(FarmListQuery q) =>
        [for (final f in q.run(farms)) f.name];

    test('nearest and farthest both keep unknown distances last', () {
      expect(
        names(FarmListQuery(now: _now)),
        ['Zebra', 'Visited', 'Reaped', 'apple', 'Nowhere'],
      );
      expect(
        names(FarmListQuery(now: _now, order: SortOrder.farthestToNearby)),
        ['apple', 'Reaped', 'Visited', 'Zebra', 'Nowhere'],
      );
    });

    test('names sort without caring about capitals', () {
      expect(
        names(FarmListQuery(now: _now, order: SortOrder.nameAsc)),
        ['apple', 'Nowhere', 'Reaped', 'Visited', 'Zebra'],
      );
    });

    test('each filter keeps the right farms', () {
      List<String> by(QuickFarmFilter f, [Set<String> queued = const {}]) =>
          names(FarmListQuery(now: _now, filter: f, queued: queued));
      expect(by(QuickFarmFilter.toVisit), ['Zebra', 'apple', 'Nowhere']);
      expect(by(QuickFarmFilter.toVisit, {'Zebra'}), ['apple', 'Nowhere']);
      expect(by(QuickFarmFilter.harvestSoon), ['Zebra']);
      expect(by(QuickFarmFilter.recentlyVisited), ['Visited']);
      expect(by(QuickFarmFilter.completed), ['Visited', 'Reaped']);
    });

    test('search reads farm, place, crop, farmer and phone', () {
      for (final q in ['zeb', 'nashik zebra', 'ZEBRA jack', 'ravi zebra']) {
        expect(names(FarmListQuery(now: _now, text: q)), ['Zebra'], reason: q);
      }
      expect(names(FarmListQuery(now: _now, text: '9988776655')).length, 5);
      expect(names(FarmListQuery(now: _now, text: 'mango')), isEmpty);
    });
  });

  group('screen', () {
    const longName =
        'శ్రీ వెంకటేశ్వర స్వామి సేంద్రియ పనస తోట మరియు వ్యవసాయ క్షేత్రం';

    Future<void> pump(
      WidgetTester tester,
      Widget screen, {
      Future<List<Farm>> Function()? farms,
      Future<List<FarmInvitation>> Function()? invitations,
      Completer<void>? accept,
      String locale = 'en',
      double width = 320,
      double textScale = 1.3,
    }) async {
      final replies = SavedReplies(folder: () async => null);
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWithValue(null),
            farmsProvider.overrideWith(
              (_) => SavedNotifier(replies, farms ?? () async => []),
            ),
            farmInvitationsProvider.overrideWith(
              (_) => SavedNotifier(replies, invitations ?? () async => []),
            ),
            farmProvider.overrideWith(
              (_, id) => SavedNotifier(replies, () async => null),
            ),
            if (accept != null)
              farmRepositoryProvider.overrideWithValue(_Repository(accept)),
          ],
          child: MaterialApp(
            theme: AppTheme.forLocale(Locale(locale)),
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: screen),
          ),
        ),
      );
    }

    for (final locale in ['en', 'te', 'kn']) {
      testWidgets('long names and big distances fit, $locale', (tester) async {
        await pump(
          tester,
          const FarmsScreen(),
          locale: locale,
          farms: () async => [
            _farm(longName, km: 1234.5, farmer: longName, harvest: _now),
            _farm('B', last: _now, status: FarmVisitStatus.visited),
          ],
        );
        await tester.pumpAndSettle();
        expect(find.text(longName), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('loading cards are as tall as real ones', (tester) async {
      final answer = Completer<List<Farm>>();
      await pump(
        tester,
        const FarmsScreen(),
        farms: () => answer.future,
        width: 360,
        textScale: 1,
      );
      await tester.pump();
      final waiting = tester.getRect(find.byType(FarmCardSkeleton).first);
      answer.complete([_farm('Zebra', km: 1, harvest: _now)]);
      await tester.pumpAndSettle();
      final real = tester.getRect(find.byType(FarmCard).first);
      expect(real.top, waiting.top);
      expect((real.height - waiting.height).abs(), lessThan(8));
    });

    testWidgets('no match offers a way back to every farm', (tester) async {
      await pump(
        tester,
        const FarmsScreen(),
        farms: () async => [_farm('Zebra')],
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'mango');
      await tester.pumpAndSettle();
      expect(find.byType(FarmCard), findsNothing);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.byType(FarmCard), findsOneWidget);
    });

    FarmInvitation near(String name) =>
        FarmInvitation(id: name, name: name, latitude: 0, longitude: 0);

    testWidgets('accepting is instant and a refusal puts the farm back',
        (tester) async {
      final server = Completer<void>();
      await pump(
        tester,
        const FarmInvitationsScreen(),
        accept: server,
        invitations: () async => [near('Hill'), near('Lake')],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Accept farm').first);
      await tester.pump();
      expect(find.text('Hill'), findsNothing, reason: 'before the server');
      server.completeError(Exception('taken'));
      await tester.pumpAndSettle();
      expect(find.text('Hill'), findsOneWidget);
      expect(find.textContaining('Hill was not accepted'), findsOneWidget);
    });
  });
}
