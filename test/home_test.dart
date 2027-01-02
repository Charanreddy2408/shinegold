import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/executive.dart';
import 'package:shine_gold/data/models/farm.dart';
import 'package:shine_gold/data/models/pending_visit.dart';
import 'package:shine_gold/data/models/pickup.dart';
import 'package:shine_gold/data/models/visit.dart';
import 'package:shine_gold/features/executive/home/home_screen.dart';
import 'package:shine_gold/features/executive/home/today.dart';
import 'package:shine_gold/features/executive/shell/executive_shell.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/motion/card_deck.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/farm_data.dart';
import 'package:shine_gold/shared/providers/harvest_reminder_provider.dart';
import 'package:shine_gold/shared/providers/procurement_data.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';
import 'package:shine_gold/shared/utils/distance_format.dart';
import 'package:shine_gold/shared/widgets/floating_bar.dart';
import 'package:shine_gold/shared/widgets/glass_board.dart';
import 'package:shine_gold/shared/widgets/quick_action.dart';
import 'package:shine_gold/shared/widgets/shine_buttons.dart';

final _now = DateTime.now();

class _NoReminders implements HarvestReminderSync {
  @override
  Future<int> sync() async => 0;
}

Farm _farm(
  String id, {
  String? name,
  FarmVisitStatus status = FarmVisitStatus.pending,
  double? km,
  DateTime? last,
  DateTime? next,
  DateTime? harvest,
}) =>
    Farm(
      id: id,
      name: name ?? 'Farm $id',
      location: 'Nashik',
      latitude: 0,
      longitude: 0,
      crop: 'Jackfruit',
      harvestDate: harvest ?? Farm.unsetHarvestDate,
      harvestType: '',
      totalAcres: 2,
      assignedExecutiveId: 'e',
      assignedExecutiveName: 'E',
      farmer: const Farmer(id: 'f', name: 'Ravi', mobile: '9988776655'),
      status: status,
      distanceKm: km,
      lastVisited: last,
      nextVisitAvailableAt: next,
    );

Visit _visit(String farmId, DateTime ended, [VisitStatus? status]) => Visit(
      id: 'v-$farmId',
      farmId: farmId,
      farmName: farmId,
      executiveId: 'e',
      executiveName: 'E',
      startedAt: ended.subtract(const Duration(minutes: 20)),
      endedAt: ended,
      status: status ?? VisitStatus.completed,
    );

PendingVisit _queued(String farmId, DateTime at) => PendingVisit(
      localId: 'q-$farmId',
      farmId: farmId,
      farmName: farmId,
      checkinLat: 0,
      checkinLng: 0,
      checkinAt: at,
      checkoutLat: 0,
      checkoutLng: 0,
      checkoutAt: at,
    );

Pickup _pickup(String id, String farm, DateTime day) => Pickup(
      id: id,
      farmId: id,
      farmName: farm,
      farmerName: 'Ravi',
      crop: 'Turmeric',
      day: day,
    );

void main() {
  group('today', () {
    final noon = DateTime(2026, 6, 10, 12);

    test('counts only visits finished today, once per farm', () {
      final today = Today.from(
        farms: [_farm('a'), _farm('b'), _farm('c')],
        visits: [
          _visit('a', noon),
          _visit('a', noon.subtract(const Duration(hours: 1))),
          _visit('b', noon.subtract(const Duration(days: 1))),
          _visit('c', noon, VisitStatus.cancelled),
        ],
        now: noon,
      );
      expect(today.done, 1);
      expect(today.toVisit.map((f) => f.id), ['b', 'c']);
      expect(today.total, 3);
    });

    test('a visit waiting on the phone counts and is not asked for again', () {
      final today = Today.from(
        farms: [_farm('a'), _farm('b')],
        queued: [
          _queued('a', noon),
          _queued('b', noon.subtract(const Duration(days: 1))),
        ],
        now: noon,
      );
      expect(today.done, 1);
      expect(today.toVisit, isEmpty);
    });

    test('started first, then nearest, then the longest wait', () {
      final past = _now.subtract(const Duration(days: 60));
      final today = Today.from(
        farms: [
          _farm('old', last: past, status: FarmVisitStatus.visited, next: past),
          _farm('never'),
          _farm('far', km: 9),
          _farm('near', km: 1),
          _farm('open', km: 20, status: FarmVisitStatus.ongoing),
          _farm(
            'waiting',
            status: FarmVisitStatus.visited,
            next: _now.add(const Duration(days: 3)),
          ),
          _farm('gone', status: FarmVisitStatus.harvested),
        ],
        now: _now,
      );
      expect(
        today.toVisit.map((f) => f.id),
        ['open', 'near', 'far', 'never', 'old'],
      );
    });

    test('harvest list holds the next 14 days only', () {
      final today = Today.from(
        farms: [
          _farm('past', harvest: noon.subtract(const Duration(days: 2))),
          _farm('late', harvest: noon.add(const Duration(days: 20))),
          _farm('second', harvest: noon.add(const Duration(days: 5))),
          _farm('today', harvest: DateTime(2026, 6, 10)),
          _farm('unset'),
        ],
        now: noon,
      );
      expect(today.harvestSoon.map((f) => f.id), ['today', 'second']);
    });
  });

  test('a distance has a decimal only when it says something', () {
    expect(formatKm(22), '22');
    expect(formatKm(21.97), '22');
    expect(formatKm(5.1), '5.1');
    expect(formatKm(227.94), '227.9');
  });

  group('screen', () {
    const longName =
        'శ్రీ వెంకటేశ్వర స్వామి సేంద్రియ పనస తోట మరియు వ్యవసాయ క్షేత్రం';

    Future<void> pump(
      WidgetTester tester, {
      required Future<List<Farm>> Function() load,
      String locale = 'en',
      double width = 320,
      double height = 2400,
      double letters = 1.3,
      List<Pickup> pickups = const [],
      Widget home = const Scaffold(body: HomeScreen()),
    }) async {
      final replies = SavedReplies(folder: () async => null);
      tester.view.physicalSize = Size(width, height);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = letters;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            currentUserProvider.overrideWithValue(null),
            harvestReminderSyncProvider.overrideWith((_) => _NoReminders()),
            farmsProvider.overrideWith((_) => SavedNotifier(replies, load)),
            myVisitsProvider.overrideWith(
              (_) => SavedNotifier(replies, () async => <Visit>[]),
            ),
            pickupsProvider.overrideWith(
              (_) => SavedNotifier(replies, () async => pickups),
            ),
            farmProvider.overrideWith(
              (_, id) => SavedNotifier(replies, () async => null),
            ),
            executiveDashboardProvider.overrideWith(
              (_) => SavedNotifier(
                replies,
                () async => ExecutiveDashboard(
                  greetingName: '',
                  dashboardDate: _now,
                  totalFarms: 0,
                  visitedCount: 0,
                  pendingCount: 0,
                  harvestSoonCount: 0,
                  onboardedFarmsCount: 5,
                  onboardedAcresTotal: 1234567.89,
                  onboardedFarms: [
                    for (var i = 0; i < 5; i++)
                      OnboardedFarmSummary(
                        farmId: 'o$i',
                        farmName: i == 0 ? longName : 'O$i',
                        crop: '',
                        totalAcres: 12345.67,
                        status: '',
                        harvestDate: _now,
                      ),
                  ],
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.forLocale(Locale(locale)),
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: home,
          ),
        ),
      );
    }

    for (final locale in ['en', 'te', 'kn']) {
      testWidgets('long names and big numbers fit, $locale', (tester) async {
        await pump(
          tester,
          locale: locale,
          load: () async => [
            _farm('a', name: longName, km: 1234.5),
            for (var i = 0; i < 40; i++)
              _farm('$i', harvest: _now.add(const Duration(days: 2))),
          ],
        );
        await tester.pumpAndSettle();
        expect(find.text(longName), findsWidgets);
        expect(find.text('0/41'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    for (final (locale, names) in const [
      ('en', ['Home', 'Farms', 'History', 'Profile']),
      ('te', ['హోమ్', 'ఫారమ్\u200cలు', 'చరిత్ర', 'ప్రొఫైల్']),
      ('kn', ['ಹೋಮ್', 'ಫಾರ್ಮ್\u200cಗಳು', 'ಇತಿಹಾಸ', 'ಪ್ರೊಫೈಲ್']),
    ]) {
      testWidgets('the bar names its tabs, $locale', (tester) async {
        await pump(
          tester,
          locale: locale,
          height: 640,
          load: () async => [_farm('a')],
          home: const ExecutiveShell(),
        );
        for (var i = 0; i < 20; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        for (final name in names) {
          expect(
            find.descendant(
              of: find.byType(FloatingBar),
              matching: find.text(name),
            ),
            findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }

    testWidgets('the button is for the farm on top of the pile',
        (tester) async {
      await pump(
        tester,
        load: () async => [
          _farm('open', name: 'Open', status: FarmVisitStatus.ongoing),
          _farm('near', name: 'Near', km: 1),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Continue visit'), findsOneWidget);
      await tester.timedDrag(
        find.byType(CardDeck<Farm>),
        const Offset(-200, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(find.text('Start visit'), findsOneWidget);
      expect(find.text('Continue visit'), findsNothing);
    });

    testWidgets('a farm to visit is on the pile and nowhere else',
        (tester) async {
      await pump(
        tester,
        load: () async => [
          _farm('near', name: 'Near', km: 1),
          _farm('far', name: 'Far', km: 9),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('2 farms to visit'), findsOneWidget);
      for (final name in ['Near', 'Far']) {
        expect(find.text(name), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(CardDeck<Farm>),
            matching: find.text(name),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('pickups and harvests share one list, by day', (tester) async {
      await pump(
        tester,
        width: 390,
        letters: 1,
        load: () async => [
          _farm('h', name: 'Harvested', harvest: _now.add(const Duration(days: 4))),
        ],
        pickups: [
          _pickup('late', 'Ninth', _now.add(const Duration(days: 9))),
          _pickup('soon', 'Second', _now.add(const Duration(days: 2))),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Coming up'), findsOneWidget);
      double at(String line) => tester.getTopLeft(find.textContaining(line)).dy;
      expect(find.textContaining('Pickup · '), findsNWidgets(2));
      expect(at('Second'), lessThan(at('Harvest · Jackfruit')));
      expect(at('Harvest · Jackfruit'), lessThan(at('Ninth')));
    });

    testWidgets('the farmer and the way are beside the button, for the farm '
        'on top', (tester) async {
      await pump(
        tester,
        width: 390,
        letters: 1,
        load: () async => [_farm('a', name: 'A'), _farm('b', name: 'B')],
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Call Ravi'), findsOneWidget);
      // These farms have no place on the map.
      expect(find.byType(SquareAction), findsOneWidget);
      expect(
        tester.getSize(find.byType(SquareAction)).height,
        tester.getSize(find.byType(ShinePrimaryButton)).height,
      );
    });

    testWidgets('a number on the glass leads to its part of the page',
        (tester) async {
      await pump(
        tester,
        width: 390,
        height: 700,
        letters: 1,
        load: () async => [
          for (var i = 0; i < 4; i++)
            _farm('$i', harvest: _now.add(Duration(days: i + 1))),
        ],
      );
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(find.text('Farms you onboarded')).dy;
      expect(before, greaterThan(700));
      await tester.tap(find.text('Onboarded'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Farms you onboarded')).dy,
        lessThan(700),
      );
    });

    for (final locale in ['en', 'te', 'kn']) {
      testWidgets('a small phone shows the whole button, $locale',
          (tester) async {
        await pump(
          tester,
          locale: locale,
          width: 360,
          height: 640,
          letters: 1,
          load: () async => [
            for (var i = 0; i < 4; i++)
              _farm('$i', km: 4, harvest: _now.add(const Duration(days: 2))),
          ],
        );
        await tester.pumpAndSettle();
        expect(find.byType(GlassBoard), findsOneWidget);
        expect(
          tester.getBottomLeft(find.byType(ShinePrimaryButton)).dy,
          lessThan(640 - 16 - 64 - 8),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('no farms says what to do next', (tester) async {
      await pump(tester, load: () async => []);
      await tester.pumpAndSettle();
      expect(find.text('No farms yet'), findsOneWidget);
      expect(find.text('Onboard farm'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
    });

    testWidgets('first load failing offers another try', (tester) async {
      var tries = 0;
      await pump(
        tester,
        load: () async => tries++ == 0 ? throw Exception('x') : [_farm('a')],
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Start visit'), findsOneWidget);
    });
  });
}
