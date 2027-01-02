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
    expect(first.messages.map((m) => m.farm.farmId), ['1', '2', '3']);
    expect(first.messages.map((m) => m.at), everyElement(isNull));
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

  test('every farm has a message of its own, also on the same morning', () {
    final farms = [
      for (var i = 0; i < 40; i++) _farm('farm-$i', DateTime(2027, 1, 20)),
    ];
    final plan = open(noon, farms);
    expect(plan.messages, hasLength(40));
    expect(
      plan.messages.map((m) => m.at),
      everyElement(DateTime(2027, 1, 15, 9)),
    );
    // One number each, or the phone would put one in the place of another.
    final ids = {for (final m in plan.messages) m.id};
    expect(ids, hasLength(40));
    expect(ids.every((id) => id >= 0 && id <= 0x7fffffff), isTrue);
    // The same numbers the next time, so nothing is there twice.
    final again = open(noon.add(const Duration(hours: 1)), farms);
    expect({for (final m in again.messages) m.id}, ids);
  });

  test('more than a phone can hold: the soonest first, the rest later', () {
    final farms = [
      _farm('now', DateTime(2027, 1, 3)),
      for (var i = 89; i >= 0; i--)
        _farm('$i', DateTime(2027, 2).add(Duration(days: i))),
    ];
    final plan = open(noon, farms);
    expect(plan.messages, hasLength(91));
    expect(plan.due, hasLength(HarvestPlan.mostWaiting + 1));
    expect(plan.due.first.farm.farmId, 'now');
    expect(plan.due[1].farm.farmId, '0');
    // Ten weeks on, those that had to wait are handed over as well.
    final later = open(DateTime(2027, 3, 20, 12), farms);
    expect(later.due.last.farm.farmId, '89');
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
    expect(plan.messages.single.farm.farmId, 'later');
  });

  test('a harvest that is over is never told', () {
    expect(open(noon, [_farm('1', DateTime(2027))]).messages, isEmpty);
  });

  test('says which farm and when, in every language', () async {
    for (final code in ['en', 'te', 'kn']) {
      await initializeDateFormatting(code);
      final words = NotificationService.harvestWords(
        _farm('1', DateTime(2027, 1, 6)),
        noon,
        lookupAppLocalizations(Locale(code)),
      );
      expect(words.title, startsWith('Farm 1 · '));
      expect(words.title, contains('4'));
      expect(words.body, startsWith('Jackfruit · '));
      if (code == 'en') {
        expect(words.title, 'Farm 1 · Harvest in 4 days');
        expect(words.body, 'Jackfruit · Jan 6, 2027');
      }
    }
  });
}
