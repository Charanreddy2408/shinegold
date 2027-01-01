import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/config/app_config.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_farm_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/farm.dart';
import 'package:shine_gold/data/models/harvest_date_change.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/models/visit_form.dart';
import 'package:shine_gold/data/repositories/farm_repository.dart';
import 'package:shine_gold/features/executive/farm_detail/farm_detail_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/farm_data.dart';
import 'package:shine_gold/shared/providers/procurement_data.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';
import 'package:shine_gold/shared/utils/date_text.dart';

final _now = DateTime.now();

Farm _farm({
  String name = 'Green Valley',
  DateTime? harvest,
  List<VisitLog> visits = const [],
  FarmVisitStatus status = FarmVisitStatus.pending,
  DateTime? next,
  String mobile = '+91 99887 76655',
  List<AssignedExecutive> team = const [],
}) =>
    Farm(
      id: 'f1',
      name: name,
      location: 'Balaji Hills Colony, Boduppal, Medchal-Malkajgiri, Telangana',
      latitude: 0,
      longitude: 0,
      crop: 'Jackfruit',
      harvestDate: harvest ?? _now.add(const Duration(days: 12)),
      harvestType: 'Vegetable & Fruit',
      totalAcres: 123456.5,
      plantCount: 1240,
      assignedExecutiveId: 'e',
      assignedExecutiveName: 'Ravi',
      assignedExecutives: team,
      farmer: Farmer(
        id: 'x',
        name: 'శ్రీ వెంకట నరసింహమూర్తి రెడ్డి',
        mobile: mobile,
        aadharNumber: '123412341234',
      ),
      status: status,
      healthStatus: FarmHealthStatus.needsAttention,
      nextVisitAvailableAt: next,
      visitLogs: visits,
    );

VisitLog _log(int i) => VisitLog(
      id: '$i',
      farmId: 'f1',
      date: _now.subtract(Duration(days: i * 30)),
      durationMinutes: 75,
      visitedBy: 'Narasimhamurthy Charan Reddy',
      report: 'Leaves turning yellow on the east side, asked for more water',
      photoUrls: const ['a', 'b'],
      voiceNoteUrl: 'v',
    );

class _Repository extends FarmRepository {
  _Repository() : super(MockFarmDataSource());

  final sent = <DateTime>[];
  Completer<void> answer = Completer<void>();

  @override
  Future<HarvestDateChange> updateHarvestDate(
    String farmId, {
    required DateTime harvestDate,
    String? reason,
  }) async {
    sent.add(harvestDate);
    await answer.future;
    return HarvestDateChange(
      id: '1',
      farmId: farmId,
      oldDate: _now,
      newDate: harvestDate,
      changedById: 'e',
      changedByName: 'Ravi',
      changedAt: _now,
    );
  }
}

void main() {
  Future<void> pump(
    WidgetTester tester, {
    Future<Farm?> Function()? farm,
    List<Farm> list = const [],
    List<HarvestDateChange> history = const [],
    _Repository? repository,
    UserRole role = UserRole.executive,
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
    final farms = SavedNotifier<List<Farm>>(replies, () async => list);
    if (list.isNotEmpty) await farms.refresh();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(
            User(id: 'e', employeeId: 'E1', name: 'Ravi', role: role),
          ),
          farmsProvider.overrideWith((_) => farms),
          pickupsProvider.overrideWith(
            (_) => SavedNotifier(replies, () async => const []),
          ),
          farmProvider.overrideWith(
            (_, id) => SavedNotifier(replies, farm ?? () async => _farm()),
          ),
          harvestHistoryProvider.overrideWith(
            (_, id) => SavedNotifier(replies, () async => history),
          ),
          if (repository != null)
            farmRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          theme: AppTheme.forLocale(Locale(locale)),
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const FarmDetailScreen(farmId: 'f1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  String day(WidgetTester tester, DateTime date) =>
      shortDay(tester.element(find.byType(ListView).first), date);

  for (final locale in ['en', 'te', 'kn']) {
    testWidgets('long names and big numbers fit, $locale', (tester) async {
      await pump(
        tester,
        farm: () async => _farm(
          name:
              'శ్రీ వెంకటేశ్వర స్వామి సేంద్రియ పనస తోట మరియు వ్యవసాయ క్షేత్రం',
          visits: [for (var i = 1; i < 9; i++) _log(i)],
          team: const [
            AssignedExecutive(id: 'a', name: 'Narasimhamurthy Charan Reddy'),
            AssignedExecutive(id: 'b', name: 'Mani'),
          ],
        ),
        history: [
          for (var i = 0; i < 3; i++)
            HarvestDateChange(
              id: '$i',
              farmId: 'f1',
              oldDate: _now,
              newDate: _now.add(const Duration(days: 400)),
              changedById: 'e',
              changedByName: 'Narasimhamurthy Charan Reddy',
              changedAt: _now,
              reason: 'Rain for two weeks, fruit is not ready',
            ),
        ],
        role: UserRole.superAdmin,
        locale: locale,
        width: 320,
        textScale: 1.3,
      );
      for (var i = 0; i < 8; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -500));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      // The shop's answers are still on their way.
      await tester.pump(AppConfig.mockNetworkDelay);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('what the list knows shows before the farm arrives',
      (tester) async {
    final arrives = Completer<Farm?>();
    await pump(tester, farm: () => arrives.future, list: [_farm()]);
    expect(find.text('Green Valley'), findsOneWidget);
    expect(find.text('No visits recorded yet'), findsNothing);
    // Nothing to change until the whole farm is here.
    final change = find.widgetWithText(TextButton, 'Change');
    expect(tester.widget<TextButton>(change).onPressed, isNull);

    arrives.complete(_farm());
    await tester.pump();
    await tester.pump();
    expect(tester.widget<TextButton>(change).onPressed, isNotNull);
  });

  testWidgets('a farm that is gone says so', (tester) async {
    await pump(tester, farm: () async => null);
    expect(find.text('Farm not found.'), findsOneWidget);
    expect(find.text('Start visit'), findsNothing);
  });

  testWidgets('no signal and nothing saved offers another try', (tester) async {
    await pump(tester, farm: () async => throw Exception('offline'));
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('no visit button while the farm is resting', (tester) async {
    await pump(
      tester,
      farm: () async => _farm(
        status: FarmVisitStatus.visited,
        next: _now.add(const Duration(days: 5, hours: 1)),
      ),
    );
    expect(find.text('Next visit in 5 days'), findsOneWidget);
    expect(find.text('Start visit'), findsNothing);
  });

  testWidgets('without a mobile number there is nothing to call',
      (tester) async {
    await pump(tester, farm: () async => _farm(mobile: ''));
    expect(find.text('Call'), findsNothing);
    expect(find.text('No mobile number'), findsOneWidget);
  });

  group('a new harvest date', () {
    final before = _now.add(const Duration(days: 12));

    Future<DateTime> pickAnother(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(TextButton, 'Change'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tap to pick a new date'));
      await tester.pumpAndSettle();
      // The next day, or the day before at the end of a month.
      final after = before.add(const Duration(days: 1));
      final picked = after.month == before.month
          ? after
          : before.subtract(const Duration(days: 1));
      await tester.tap(find.text('${picked.day}').last);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save harvest date'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      return picked;
    }

    testWidgets('shows at once and can be undone', (tester) async {
      final repository = _Repository();
      await pump(tester, repository: repository);
      final picked = await pickAnother(tester);
      // Still waiting for the server.
      expect(find.text(day(tester, picked)), findsOneWidget);

      repository.answer.complete();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(repository.sent.length, 2);
      expect(DateUtils.isSameDay(repository.sent.last, before), isTrue);
      await tester.pumpAndSettle(const Duration(seconds: 6));
    });

    testWidgets('goes back when the server refuses', (tester) async {
      final repository = _Repository();
      await pump(tester, repository: repository);
      final picked = await pickAnother(tester);
      repository.answer.completeError(Exception('no'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(day(tester, picked)), findsNothing);
      expect(find.text(day(tester, before)), findsOneWidget);
      expect(find.textContaining('Harvest date not changed.'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 6));
    });
  });
}
