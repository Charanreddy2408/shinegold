import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_admin_datasource.dart';
import 'package:shine_gold/data/datasources/mock/mock_auth_datasource.dart';
import 'package:shine_gold/data/datasources/mock/mock_farm_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/executive.dart';
import 'package:shine_gold/data/models/farm.dart';
import 'package:shine_gold/data/models/password_reset_request.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/models/visit.dart';
import 'package:shine_gold/data/models/visit_form.dart';
import 'package:shine_gold/data/repositories/auth_repository.dart';
import 'package:shine_gold/data/repositories/executive_repository.dart';
import 'package:shine_gold/data/repositories/farm_repository.dart';
import 'package:shine_gold/features/executive/farm_detail/farm_detail_screen.dart';
import 'package:shine_gold/features/super_admin/dashboard/admin_dashboard_screen.dart';
import 'package:shine_gold/shared/widgets/farm_graphs.dart';
import 'package:shine_gold/shared/widgets/floating_bar.dart';
import 'package:shine_gold/shared/widgets/glass_board.dart';
import 'package:shine_gold/features/super_admin/executives/admin_executive_profile_screen.dart';
import 'package:shine_gold/features/super_admin/farmers/farmers_screen.dart';
import 'package:shine_gold/features/super_admin/farms/farms_by_state_screen.dart';
import 'package:shine_gold/features/super_admin/harvests/harvests_screen.dart';
import 'package:shine_gold/features/super_admin/profile/account_button.dart';
import 'package:shine_gold/features/super_admin/profile/admin_profile_screen.dart';
import 'package:shine_gold/features/super_admin/nearby/nearby_card.dart';
import 'package:shine_gold/features/super_admin/password_reset/admin_password_reset_screen.dart';
import 'package:shine_gold/features/super_admin/shell/admin_shell.dart';
import 'package:shine_gold/features/visits/presentation/widgets/my_visit_rows.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/admin_data.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/farm_data.dart';
import 'package:shine_gold/shared/providers/harvest_reminder_provider.dart';
import 'package:shine_gold/shared/providers/location_provider.dart';
import 'package:shine_gold/shared/providers/nearby_farms_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';
import 'package:shine_gold/shared/utils/farm_filters.dart';
import 'package:shine_gold/shared/utils/india_map.dart';
import 'package:shine_gold/shared/utils/location_coords.dart';
import 'package:shine_gold/shared/widgets/animated_loading.dart';
import 'package:shine_gold/shared/widgets/balanced_text.dart';
import 'package:shine_gold/shared/widgets/plus_menu.dart';
import 'package:shine_gold/shared/widgets/profile_page.dart';
import 'package:shine_gold/shared/widgets/refresh_mark.dart';
import 'package:shine_gold/shared/widgets/shine_card.dart';
import 'package:shine_gold/shared/widgets/stat_tile.dart';
import 'package:shine_gold/shared/widgets/user_avatar.dart';

final _now = DateTime.now();

Farm _farm(
  String id, {
  String? name,
  String location = 'Nashik, Maharashtra',
  double lat = 0,
  double lng = 0,
  FarmVisitStatus status = FarmVisitStatus.pending,
  List<AssignedExecutive> team = const [],
  String mobile = '9988776655',
  String farmer = 'Suresh',
  DateTime? harvest,
  bool teamListed = true,
}) =>
    Farm(
      id: id,
      name: name ?? 'Farm $id',
      location: location,
      latitude: lat,
      longitude: lng,
      crop: 'Jackfruit',
      harvestDate: harvest ?? _now,
      harvestType: 'Fruit',
      totalAcres: 2.5,
      plantCount: 10,
      assignedExecutiveId: team.isEmpty ? '' : team.first.id,
      assignedExecutiveName: team.isEmpty ? '' : team.first.name,
      assignedExecutives: teamListed ? team : const [],
      farmer: Farmer(
        id: '',
        name: farmer,
        mobile: mobile,
        aadharNumber: '123412341234',
      ),
      status: status,
      nextVisitAvailableAt: status == FarmVisitStatus.visited
          ? _now.add(const Duration(days: 9))
          : null,
    );

const _ravi = Executive(
  id: 'e1',
  employeeId: 'EXEC001',
  name: 'Ravi Kumar',
  mobile: '9876543210',
);
const _mani = Executive(
  id: 'e2',
  employeeId: 'EXEC002',
  name: 'శ్రీ వెంకట నరసింహమూర్తి రెడ్డి',
  mobile: '9876543211',
);
const _raviOnFarm = AssignedExecutive(id: 'e1', name: 'Ravi Kumar');

class _Executives extends ExecutiveRepository {
  _Executives() : super(MockExecutiveDataSource());

  final sent = <bool>[];
  Object? refusal;

  @override
  Future<void> setBlocked(String id, {required bool blocked}) async {
    sent.add(blocked);
    if (refusal != null) throw refusal!;
  }
}

class _Farms extends FarmRepository {
  _Farms() : super(MockFarmDataSource());

  final sent = <List<String>>[];
  Completer<void> answer = Completer<void>();

  @override
  Future<List<String>> assignFarmExecutives(
    String farmId, {
    required List<String> executiveIds,
    String mode = 'replace',
  }) async {
    sent.add(executiveIds);
    await answer.future;
    return executiveIds;
  }
}

/// The phone as a test wants it: what it answers, and when.
class _Place extends LocationNotifier {
  _Place(this.answer);

  LocationState answer;
  var asked = 0;

  @override
  Future<void> requestLocation() async {
    asked++;
    state = state.copyWith(loading: true);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    state = answer;
  }

  @override
  Future<void> startPeriodicTracking({
    Duration interval = const Duration(minutes: 3),
  }) async {}
}

class _NoReminders implements HarvestReminderSync {
  @override
  Future<int> sync() async => 0;
}

class _Auth extends AuthRepository {
  _Auth() : super(MockAuthDataSource());

  final approved = <String>[];

  @override
  Future<void> approvePasswordReset({
    String? requestId,
    String? employeeId,
  }) async =>
      approved.add(requestId!);
}

void main() {
  /// The server as these tests see it. A refresh reads it again.
  late List<Farm> farms;
  late List<Executive> team;
  late List<PasswordResetRequestItem> resets;

  setUp(() {
    farms = [];
    team = const [_ravi, _mani];
    resets = [];
  });

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    List<Override> overrides = const [],
    String locale = 'en',
    double width = 360,
    double textScale = 1,
  }) async {
    final replies = SavedReplies(folder: () async => null);
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    SavedNotifier<T> saved<T>(T Function() read) =>
        SavedNotifier<T>(replies, () async => read());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(
            const User(
              id: 'a',
              employeeId: 'ADMIN001',
              name: 'Priya Mehta',
              role: UserRole.superAdmin,
            ),
          ),
          farmsProvider.overrideWith((_) => saved(() => farms)),
          farmProvider.overrideWith((_, id) => saved(() => farms.first)),
          harvestHistoryProvider.overrideWith((_, id) => saved(() => const [])),
          teamProvider.overrideWith((_) => saved(() => team)),
          passwordResetsProvider.overrideWith((_) => saved(() => resets)),
          farmersProvider.overrideWith(
            (_) => saved(() => [for (final f in farms) f.farmer]),
          ),
          executiveVisitsProvider
              .overrideWith((_, id) => saved(() => const <Visit>[])),
          adminStatsProvider.overrideWith(
            (_) => saved(
              () => const DashboardStats(
                totalFarms: 99,
                farmersOnboarded: 7,
                totalExecutives: 2,
                totalVisits: 31,
              ),
            ),
          ),
          nearbyFarmsProvider.overrideWithValue(const NearbyFarms()),
          adminWeekProvider.overrideWith(
            (_) => saved(
              () => const DashboardStats(
                totalFarms: 0,
                farmersOnboarded: 0,
                totalExecutives: 0,
                totalVisits: 4,
              ),
            ),
          ),
          ...overrides,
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  group('dashboard', () {
    testWidgets('counts only what the farms really say', (tester) async {
      farms = [
        _farm('1', team: const [_raviOnFarm]),
        _farm('2', status: FarmVisitStatus.visited, team: const [_raviOnFarm]),
        _farm('3', status: FarmVisitStatus.visited),
      ];
      await pump(tester, const AdminDashboardScreen());

      final board = tester.widget<GlassBoard>(find.byType(GlassBoard));
      double? tile(String label) => [
            ...board.main,
            ...board.company,
            ...board.ahead
          ].singleWhere((reading) => reading.label == label).value;
      expect(tile('Farms'), 3);
      expect(tile('Farms to visit'), 1);
      expect(tile('Total acres'), 7.5);
      expect(find.text('1 farm has no executive'), findsOneWidget);
      expect(find.textContaining('needs a new password'), findsNothing);
    });

    testWidgets('shows its own shapes while it loads, never a bare page',
        (tester) async {
      SavedNotifier<T> never<T>() => SavedNotifier<T>(
            SavedReplies(folder: () async => null),
            () => Completer<T>().future,
          );
      for (final scale in [1.0, 1.3]) {
        await pump(
          tester,
          const AdminDashboardScreen(),
          textScale: scale,
          width: 320,
          overrides: [
            farmsProvider.overrideWith((_) => never()),
            adminStatsProvider.overrideWith((_) => never()),
          ],
        );
        expect(tester.takeException(), isNull);
        // No dash: nothing has failed.
        expect(find.text('–'), findsNothing);
        expect(
          find.descendant(
            of: find.byType(GlassBoard),
            matching: find.byType(SkeletonLine),
          ),
          findsNWidgets(7),
        );
        // The sheet is filled from side to side.
        final cards = find.byType(ShineCard);
        expect(cards, findsAtLeastNWidgets(3));
        expect(tester.getSize(cards.first).width, 320 - 2 * 16);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('has no number for what it could not load', (tester) async {
      farms = [_farm('1')];
      await pump(
        tester,
        const AdminDashboardScreen(),
        overrides: [
          adminStatsProvider.overrideWith(
            (_) => SavedNotifier<DashboardStats>(
              SavedReplies(folder: () async => null),
              () async => throw Exception('No signal'),
            ),
          ),
        ],
      );
      final board = tester.widget<GlassBoard>(find.byType(GlassBoard));
      expect(board.main.first.value, isNull);
      expect(find.text('–'), findsNWidgets(3));
    });

    testWidgets('always shows the farms around you', (tester) async {
      farms = [_farm('1')];
      Future<void> show(NearbyFarms near) => pump(
            tester,
            const AdminDashboardScreen(),
            overrides: [nearbyFarmsProvider.overrideWithValue(near)],
          );

      await show(const NearbyFarms());
      expect(find.text('Farms near you'), findsOneWidget);
      expect(find.text('Turn on'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      final far = _farm('far').copyWith(distanceKm: 227.94);
      await show(NearbyFarms(closest: far, hasPlace: true));
      expect(
        find.text('No farms within 25 km. Closest farm is 227.9 km away.'),
        findsOneWidget,
      );
      expect(find.text('227.9 km'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      final close = [
        for (var i = 1; i < 6; i++)
          _farm('n$i').copyWith(distanceKm: i.toDouble()),
      ];
      await show(
        NearbyFarms(farms: close, closest: close.first, hasPlace: true),
      );
      expect(find.text('3 km'), findsOneWidget);
      expect(find.text('4 km'), findsNothing);
      expect(find.text('Show all 5'), findsOneWidget);
    });

    testWidgets('looking again turns, and then says how it went',
        (tester) async {
      farms = [_farm('1')];
      final place = _Place(const LocationState(permissionGranted: true));
      final close = _farm('near').copyWith(distanceKm: 2);
      await pump(
        tester,
        const AdminDashboardScreen(),
        overrides: [
          locationProvider.overrideWith((_) => place),
          nearbyFarmsProvider.overrideWithValue(
            NearbyFarms(farms: [close], closest: close, hasPlace: true),
          ),
        ],
      );
      double turned() => tester
          .widget<RotationTransition>(
            find.descendant(
              of: find.byType(RefreshMark),
              matching: find.byType(RotationTransition),
            ),
          )
          .turns
          .value;
      final tick = find.byIcon(Icons.check_rounded);
      Future<void> wait(int milliseconds) async {
        for (var t = 0; t < milliseconds; t += 50) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await tester.tap(find.byType(RefreshMark));
      await wait(400);
      // The phone has answered long ago, and the arrow still goes round.
      expect(turned(), inExclusiveRange(0, 1));
      expect(tick, findsNothing);
      await wait(1000);
      expect(turned(), 0);
      expect(tick, findsOneWidget);
      expect(find.text('Updated just now'), findsOneWidget);
      await wait(6000);
      expect(tick, findsNothing);
      expect(find.text('Updated just now'), findsNothing);

      place.answer = const LocationState(problem: LocationProblem.off);
      await tester.tap(find.byType(RefreshMark));
      await wait(2000);
      expect(tick, findsNothing);
      expect(find.text('Location is off on this phone.'), findsOneWidget);
      expect(find.text('Turn on'), findsOneWidget);
      expect(find.text('2 km'), findsOneWidget);

      place.answer = const LocationState(problem: LocationProblem.notFound);
      await tester.tap(find.byType(RefreshMark));
      await wait(2000);
      expect(
        find.text('The phone could not find where you are.'),
        findsOneWidget,
      );
      place.answer = const LocationState();
      await tester.tap(find.text('Retry'));
      await wait(200);
      expect(place.asked, 4);
      expect(find.textContaining('could not find'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('no farm picture falls into the list of states',
        (tester) async {
      farms = [_farm('1')];
      final close = farms.single.copyWith(distanceKm: 2);
      await pump(
        tester,
        const AdminDashboardScreen(),
        overrides: [
          nearbyFarmsProvider.overrideWithValue(
            NearbyFarms(farms: [close], closest: close, hasPlace: true),
          ),
          indiaMapProvider.overrideWith((_) async => const IndiaMap([])),
        ],
      );
      bool flies() => tester
          .widgetList<HeroMode>(
            find.ancestor(
              of: find.byType(NearbyCard, skipOffstage: false),
              matching: find.byType(HeroMode, skipOffstage: false),
            ),
          )
          .every((mode) => mode.enabled);
      expect(flies(), isTrue);
      final board = tester.widget<GlassBoard>(find.byType(GlassBoard));
      board.main.last.onTap!();
      await tester.pump();
      expect(flies(), isFalse);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(FarmsByStateScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(flies(), isFalse);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.byType(FarmsByStateScreen), findsNothing);
      // To a farm's own page its picture flies as before.
      expect(flies(), isTrue);
    });

    testWidgets('asks for nothing when nothing is waiting', (tester) async {
      farms = [
        _farm('1', status: FarmVisitStatus.visited, team: const [_raviOnFarm]),
      ];
      await pump(tester, const AdminDashboardScreen());

      expect(find.text('Needs you'), findsNothing);
    });

    for (final locale in ['en', 'te', 'kn']) {
      testWidgets('fits a small phone with large text, $locale',
          (tester) async {
        farms = [for (var i = 0; i < 30; i++) _farm('$i')];
        await pump(
          tester,
          const AdminDashboardScreen(),
          locale: locale,
          width: 320,
          textScale: 1.3,
        );
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -900),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('back goes to the dashboard first, and the lists are whole again',
      (tester) async {
    farms = [
      _farm('1', name: 'Hilltop'),
      _farm('2', name: 'Riverside', status: FarmVisitStatus.visited),
    ];
    var left = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') left++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await pump(
      tester,
      const AdminShell(),
      overrides: [
        harvestReminderSyncProvider.overrideWith((_) => _NoReminders()),
      ],
    );
    final ref = ProviderScope.containerOf(
      tester.element(find.byType(AdminShell)),
    );
    for (final tab in [3, 2, 1]) {
      ref.read(adminTabIndexProvider.notifier).state = tab;
      await settle();
      await tester.binding.handlePopRoute();
      await settle();
      expect(ref.read(adminTabIndexProvider), 0);
      expect(left, 0);
    }

    ref.read(adminTabIndexProvider.notifier).state = 1;
    ref.read(adminFarmFilterProvider.notifier).state = QuickFarmFilter.toVisit;
    await settle();
    await tester.enterText(find.byType(TextField), 'zzz');
    await settle();
    expect(find.text('Hilltop'), findsNothing);
    await tester.binding.handlePopRoute();
    await settle();
    ref.read(adminTabIndexProvider.notifier).state = 1;
    await settle();
    expect(find.text('Hilltop'), findsOneWidget);
    expect(find.text('Riverside'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settle();
    await tester.binding.handlePopRoute();
    expect(left, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  test('farms with nobody looking after them can be listed', () {
    final found = FarmListQuery(
      filter: QuickFarmFilter.unassigned,
      now: _now,
    ).run([
      _farm('1', team: const [_raviOnFarm]),
      _farm('2'),
    ]);
    expect(found.map((f) => f.id), ['2']);
  });

  group('who looks after a farm', () {
    Future<void> choose(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        find.text('Ravi Kumar'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Change').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_mani.name));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }

    testWidgets('changes at once and can be undone', (tester) async {
      farms = [
        _farm('1', team: const [_raviOnFarm]),
      ];
      final repository = _Farms();
      await pump(
        tester,
        const FarmDetailScreen(farmId: '1'),
        overrides: [farmRepositoryProvider.overrideWithValue(repository)],
      );
      await choose(tester);

      // The server has not answered yet.
      expect(find.text(_mani.name), findsOneWidget);
      expect(repository.sent.single, ['e1', 'e2']);

      repository.answer.complete();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(repository.sent.last, ['e1']);
      await tester.pumpAndSettle(const Duration(seconds: 6));
    });

    testWidgets('keeps the only person a short reply names', (tester) async {
      farms = [
        _farm('1', team: const [_raviOnFarm], teamListed: false),
      ];
      final repository = _Farms()..answer.complete();
      await pump(
        tester,
        const FarmDetailScreen(farmId: '1'),
        overrides: [farmRepositoryProvider.overrideWithValue(repository)],
      );
      await choose(tester);
      expect(repository.sent.single, ['e1', 'e2']);
      await tester.pumpAndSettle(const Duration(seconds: 6));
    });

    testWidgets('comes back when the server refuses', (tester) async {
      farms = [
        _farm('1', team: const [_raviOnFarm]),
      ];
      final repository = _Farms();
      await pump(
        tester,
        const FarmDetailScreen(farmId: '1'),
        overrides: [farmRepositoryProvider.overrideWithValue(repository)],
      );
      await choose(tester);
      expect(find.text(_mani.name), findsOneWidget);

      repository.answer.completeError(Exception('No signal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(_mani.name), findsNothing);
      expect(find.textContaining('Executives not changed.'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 8));
    });
  });

  group('blocking an executive', () {
    Future<void> block(WidgetTester tester) async {
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block executive'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    testWidgets('is sent once and can be undone', (tester) async {
      final repository = _Executives();
      await pump(
        tester,
        const AdminExecutiveProfileScreen(executive: _ravi),
        overrides: [
          executiveRepositoryProvider.overrideWithValue(repository),
        ],
      );
      await block(tester);
      expect(repository.sent, [true]);
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(repository.sent, [true, false]);
      await tester.pumpAndSettle(const Duration(seconds: 6));
    });

    for (final locale in ['en', 'te', 'kn']) {
      testWidgets(
          'has the person on top, and the name in the bar later, '
          '$locale', (tester) async {
        final person = _mani.copyWith(status: ExecutiveStatus.blocked);
        team = [person];
        farms = [for (var i = 0; i < 9; i++) _farm('$i')];
        await pump(
          tester,
          AdminExecutiveProfileScreen(executive: person),
          locale: locale,
          width: 320,
          textScale: 1.3,
          overrides: [
            executiveVisitsProvider.overrideWith(
              (_, id) => SavedNotifier<List<Visit>>(
                SavedReplies(folder: () async => null),
                () async => [
                  for (var i = 0; i < 30; i++)
                    Visit(
                      id: 'v$i',
                      farmId: '1',
                      farmName: 'Farm 1',
                      executiveId: 'e2',
                      executiveName: person.name,
                      startedAt: _now.subtract(Duration(days: i)),
                      status: VisitStatus.completed,
                    ),
                ],
              ),
            ),
          ],
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        final l10n = lookupAppLocalizations(Locale(locale));
        double top(Finder what) => tester.getTopLeft(what).dy;
        final large = find.descendant(
          of: find.byType(PersonHead),
          matching: find.byType(BalancedText),
        );
        final order = [
          top(find.byType(UserAvatar).first),
          top(large),
          top(find.text(l10n.blockedLabel)),
          top(find.textContaining('EXEC002')),
          top(find.text(person.mobile)),
          top(find.text(l10n.whatsapp)),
          top(find.byType(StatGrid)),
        ];
        expect(order, [...order]..sort());

        double inBar() => tester
            .widget<AnimatedOpacity>(
              find.descendant(
                of: find.byType(NameInBar),
                matching: find.byType(AnimatedOpacity),
              ),
            )
            .opacity;
        expect(inBar(), 0);
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -500),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(inBar(), 1);
        for (var i = 0; i < 12; i++) {
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -600),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
        expect(find.byType(MyVisitRow), findsWidgets);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      });
    }

    testWidgets('says so when it did not work', (tester) async {
      final repository = _Executives()..refusal = Exception('No signal');
      await pump(
        tester,
        const AdminExecutiveProfileScreen(executive: _ravi),
        overrides: [
          executiveRepositoryProvider.overrideWithValue(repository),
        ],
      );
      await block(tester);
      expect(find.text('Blocked'), findsNothing);
      expect(
        find.textContaining('Nothing changed for Ravi Kumar.'),
        findsOneWidget,
      );
      await tester.pumpAndSettle(const Duration(seconds: 8));
    });
  });

  group('farmers', () {
    test('are matched to their farms by mobile number', () {
      final list = [
        _farm('1', mobile: '+91 99887 76655', farmer: 'Suresh K'),
        _farm('2', mobile: '9988776655'),
        _farm('3', mobile: '9988776600'),
      ];
      const farmer = Farmer(
        id: 'f',
        name: 'Suresh Kulkarni',
        mobile: '09988776655',
        aadharNumber: '',
      );
      expect(farmsOfFarmer(farmer, list).map((f) => f.id), ['1', '2']);
    });

    test('without a number are matched by name, never to each other', () {
      final list = [
        _farm('1', mobile: '', farmer: 'Suresh'),
        _farm('2', mobile: '', farmer: 'Lakshmi'),
      ];
      const farmer =
          Farmer(id: 'f', name: 'Lakshmi', mobile: '', aadharNumber: '');
      expect(farmsOfFarmer(farmer, list).map((f) => f.id), ['2']);
    });

    testWidgets('long names fit a small phone', (tester) async {
      farms = [
        for (var i = 0; i < 8; i++)
          _farm('$i', farmer: 'శ్రీ వెంకట నరసింహమూర్తి చరణ్ రెడ్డి గారు $i'),
      ];
      await pump(
        tester,
        const FarmersScreen(),
        locale: 'te',
        width: 320,
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('farms around you', () {
    const here = LocationCoords(latitude: 17.38, longitude: 78.48);

    test('are the ones within 25 km, nearest first', () {
      final near = NearbyFarms.from(
        [
          _farm('far', lat: 19, lng: 78.48),
          _farm('b', lat: 17.5, lng: 78.48),
          _farm('a', lat: 17.39, lng: 78.48),
          _farm('no place'),
        ],
        here,
      );
      expect(near.farms.map((f) => f.id), ['a', 'b']);
      expect(near.closestKm, closeTo(1.1, 0.1));
      expect(near.hasPlace, isTrue);
    });

    test('are not guessed when the place is not known', () {
      final near = NearbyFarms.from(
          [_farm('a', lat: 17, lng: 78)], const LocationCoords());
      expect(near.hasPlace, isFalse);
      expect(near.farms, isEmpty);
    });
  });

  testWidgets('farms are grouped by state', (tester) async {
    // An earlier test may have left the file half read in its own clock.
    rootBundle.clear();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final map = (await tester.runAsync(
      () => container.read(indiaMapProvider.future),
    ))!;
    final groups = map.group([
      _farm('1', location: 'Boduppal, Telangana'),
      _farm('2', location: 'Plot 4', lat: 17.38, lng: 78.48),
      _farm('3', location: 'Mysuru, Karnataka'),
      _farm('4', location: 'Somewhere'),
    ]);
    expect(
      [for (final (state, list) in groups) (state, list.length)],
      [('Telangana', 2), ('Karnataka', 1), (null, 1)],
    );
  });

  testWidgets('the harvest calendar moves by month', (tester) async {
    final next = DateTime(_now.year, _now.month + 1, 12);
    farms = [_farm('1', name: 'Hilltop', harvest: next)];
    await pump(tester, const HarvestsScreen());
    expect(find.text('No harvest this month'), findsOneWidget);
    expect(find.text('Hilltop'), findsNothing);

    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text(DateFormat.yMMMM('en').format(next)), findsOneWidget);
    expect(find.text('Hilltop'), findsOneWidget);
  });

  testWidgets('a column of harvests ahead opens its own month', (tester) async {
    DateTime month(int ahead) => DateTime(_now.year, _now.month + ahead, 12);
    farms = [
      _farm('1', name: 'Hilltop', harvest: month(2)),
      _farm('2', name: 'Riverside', harvest: month(4)),
    ];
    await pump(
      tester,
      const AdminShell(),
      overrides: [
        harvestReminderSyncProvider.overrideWith((_) => _NoReminders()),
      ],
    );
    final ref = ProviderScope.containerOf(
      tester.element(find.byType(AdminShell)),
    );
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> open(int ahead) async {
      ref.read(adminTabIndexProvider.notifier).state = 0;
      await settle();
      tester
          .widget<HarvestsAheadCard>(
            find.byType(HarvestsAheadCard, skipOffstage: false),
          )
          .onOpen!(DateTime(_now.year, _now.month + ahead));
      await settle();
      expect(ref.read(adminTabIndexProvider), 3);
      expect(
        find.text(DateFormat.yMMMM('en').format(month(ahead))),
        findsOneWidget,
      );
    }

    await open(2);
    expect(find.text('Hilltop'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzz');
    await settle();
    // From another month, and with a forgotten search.
    await open(4);
    expect(find.text('Riverside'), findsOneWidget);
    expect(find.text('Hilltop'), findsNothing);

    // From the bottom bar it stays where it was.
    ref.read(adminTabIndexProvider.notifier).state = 0;
    await settle();
    ref.read(adminTabIndexProvider.notifier).state = 3;
    await settle();
    expect(find.text('Riverside'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  for (final locale in ['en', 'te', 'kn']) {
    testWidgets('the plus and the photo fit a small phone ($locale)',
        (tester) async {
      farms = [_farm('1', name: 'Hilltop')];
      await pump(
        tester,
        const AdminShell(),
        width: 320,
        textScale: 1.3,
        locale: locale,
        overrides: [
          harvestReminderSyncProvider.overrideWith((_) => _NoReminders()),
        ],
      );
      Future<void> settle() async {
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      final l10n = lookupAppLocalizations(Locale(locale));
      await settle();
      for (final name in [
        l10n.navHome,
        l10n.navFarms,
        l10n.navTeam,
        l10n.navHarvests,
      ]) {
        expect(
          find.descendant(
            of: find.byType(FloatingBar),
            matching: find.text(name),
          ),
          findsOneWidget,
        );
      }
      await tester.tap(find.byType(PlusButton));
      await settle();
      final card = find.byType(PlusMenuList);
      for (final word in [
        l10n.plusFarm,
        l10n.plusExecutive,
        l10n.plusLead,
        l10n.plusOrder,
        l10n.plusPickup,
        l10n.nearbyFarms,
        l10n.farmers,
        l10n.interactions,
        l10n.storeTitle,
        l10n.procurement,
        l10n.passwordResets,
      ]) {
        expect(
          find.descendant(of: card, matching: find.text(word)),
          findsOneWidget,
        );
      }
      await tester.binding.handlePopRoute();
      await settle();
      expect(card, findsNothing);

      await tester.tap(find.byType(AccountButton));
      await settle();
      // Straight to the profile, with the way out on it.
      expect(find.byType(AdminProfileScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(l10n.logout),
        200,
        scrollable: find
            .descendant(
              of: find.byType(AdminProfileScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await settle();
      await tester.tap(find.text(l10n.logout));
      await settle();
      expect(find.text(l10n.logoutQuestion), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('a list that finds nothing offers the whole app', (tester) async {
    farms = [
      _farm('1', name: 'Hilltop', farmer: 'Srinivas', mobile: '9911223344'),
    ];
    await pump(
      tester,
      const AdminShell(),
      overrides: [
        harvestReminderSyncProvider.overrideWith((_) => _NoReminders()),
      ],
    );
    final ref = ProviderScope.containerOf(
      tester.element(find.byType(AdminShell)),
    );
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    for (final (tab, hint) in [
      (1, 'Search in farms'),
      (2, 'Search in team'),
      (3, 'Search in harvests'),
    ]) {
      ref.read(adminTabIndexProvider.notifier).state = tab;
      await settle();
      expect(find.text(hint), findsOneWidget);
    }
    // Harvests are found by the farmer's number, as it is written.
    await tester.enterText(find.byType(TextField), '99112 23');
    await settle();
    expect(find.text('Hilltop'), findsOneWidget);

    ref.read(adminTabIndexProvider.notifier).state = 2;
    await settle();
    await tester.enterText(find.byType(TextField), 'Hilltop');
    await settle();
    await tester.tap(find.text('Search the whole app for “Hilltop”'));
    await settle();
    expect(find.text('Universal search'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Hilltop'), findsOneWidget);

    // Somebody of the team, by a part of the number, opens on their own page.
    await tester.enterText(find.byType(TextField).last, '98765 4321');
    await settle();
    expect(find.widgetWithText(ListTile, 'Ravi Kumar'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(ListTile),
        matching: find.text('Ravi Kumar'),
      ),
    );
    await settle();
    expect(find.byType(AdminExecutiveProfileScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a new password is approved only after the warning',
      (tester) async {
    resets = [
      PasswordResetRequestItem(
        id: 'r1',
        userId: 'e1',
        employeeId: 'EXEC001',
        userName: 'Ravi Kumar',
        status: 'pending',
        requestedAt: _now,
      ),
    ];
    final repository = _Auth();
    await pump(
      tester,
      const AdminPasswordResetScreen(),
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();
    expect(repository.approved, isEmpty);
    expect(find.textContaining('anyone who knows the ID'), findsOneWidget);
    expect(find.text('Call Ravi Kumar'), findsOneWidget);

    await tester.tap(find.text('Approve').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(repository.approved, ['r1']);
    await tester.pumpAndSettle(const Duration(seconds: 6));
  });
}
