import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shine_gold/data/models/harvest_reminder.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/services/harvest_plan.dart';
import 'package:shine_gold/shared/services/notification_service.dart';

HarvestReminder _farm(String id, DateTime harvest) => HarvestReminder(
      farmId: id,
      farmName: 'Farm $id',
      crop: 'Jackfruit',
      harvestType: 'fruit',
      harvestDate: harvest,
      remindOn: harvest.subtract(const Duration(days: 5)),
      daysUntilHarvest: 0,
    );

void main() {
  late Map<String, int> told;
  setUp(() => told = {});

  /// The app is opened at [now], with these harvests ahead.
  HarvestPlan open(DateTime now, List<HarvestReminder> farms) {
    final plan = HarvestPlan.from(
      farms,
      told: told,
      now: now,
      morningOf: (day) => DateTime(day.year, day.month, day.day, 9),
    );
    told = plan.told;
    return plan;
  }

  final noon = DateTime(2027, 1, 2, 12);

  test('opening the app ten times tells nothing twice', () {
    final farms = [
      _farm('1', DateTime(2027, 1, 4)),
      _farm('2', DateTime(2027, 1, 5)),
      _farm('3', DateTime(2027, 1, 6)),
    ];
    final first = open(noon, farms);
    expect(first.messages, hasLength(1));
    expect(first.messages.single.at, isNull);
    expect(first.messages.single.farms, hasLength(3));
    expect(first.added, 3);
    for (var i = 1; i <= 10; i++) {
      final again = open(noon.add(Duration(minutes: i)), farms);
      expect(again.messages, isEmpty);
      expect(again.added, 0);
    }
  });

  test('a harvest further away is told once, 5 days before at 9', () {
    final farms = [_farm('1', DateTime(2027, 1, 20))];
    for (var i = 0; i < 3; i++) {
      // Set again each time, for the same moment.
      final plan = open(noon.add(Duration(minutes: i)), farms);
      expect(plan.messages.single.at, DateTime(2027, 1, 15, 9));
    }
    expect(open(DateTime(2027, 1, 15, 10), farms).messages, isEmpty);
  });

  test('farms of the same morning share one message', () {
    final plan = open(noon, [
      _farm('1', DateTime(2027, 1, 20)),
      _farm('2', DateTime(2027, 1, 20)),
      _farm('3', DateTime(2027, 1, 21)),
    ]);
    expect([for (final m in plan.messages) m.farms.length], [2, 1]);
  });

  test('a new harvest date gives one new message', () {
    open(noon, [_farm('1', DateTime(2027, 1, 4))]);
    final moved = [_farm('1', DateTime(2027, 1, 6))];
    expect(open(noon, moved).messages, hasLength(1));
    expect(open(noon.add(const Duration(days: 1)), moved).messages, isEmpty);
  });

  test('one that had not come yet is set again after logging out', () {
    final farms = [
      _farm('due', DateTime(2027, 1, 4)),
      _farm('later', DateTime(2027, 1, 20)),
    ];
    open(noon, farms);
    told = HarvestPlan.shown(told, noon.add(const Duration(hours: 1)));
    final later = DateTime(2027, 1, 16);
    final plan = open(later, farms);
    expect(plan.messages.single.farms.single.farmId, 'later');
  });

  test('a harvest that is over is never told', () {
    expect(open(noon, [_farm('1', DateTime(2027))]).messages, isEmpty);
  });

  test('says how many, and which, in every language', () async {
    for (final code in ['en', 'te', 'kn']) {
      await initializeDateFormatting(code);
      final text = lookupAppLocalizations(Locale(code));
      final farms = [
        for (var i = 1; i < 6; i++) _farm('$i', DateTime(2027, 1, 6)),
      ];
      final many = NotificationService.harvestWords(
        HarvestMessage(at: null, farms: farms),
        noon,
        text,
      );
      expect(many.title, contains('5'));
      expect(many.body, contains('Farm 1, Farm 2, Farm 3'));
      if (code == 'en') {
        expect(many.title, '5 farms are ready to harvest this week');
        final one = NotificationService.harvestWords(
          HarvestMessage(at: null, farms: [farms.first]),
          noon,
          text,
        );
        expect(one.title, 'Harvest in 4 days');
      }
    }
  });
}
