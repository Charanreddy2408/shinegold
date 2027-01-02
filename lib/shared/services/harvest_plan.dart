import '../../data/models/harvest_reminder.dart';

/// One message about the farms that come up at the same moment.
class HarvestMessage {
  const HarvestMessage({required this.at, required this.farms});

  /// Null to say it now: the day of the reminder was over before the phone knew
  /// of the harvest.
  final DateTime? at;
  final List<HarvestReminder> farms;
}

/// What to tell about the coming harvests, and what has been told.
///
/// The app asks for this each time it is opened, so it must remember what it
/// said. A farm is told once for each harvest date. A new date is a new
/// message.
class HarvestPlan {
  const HarvestPlan({
    required this.messages,
    required this.told,
    required this.added,
  });

  /// [told] is the plan's own memory from the last time: when each farm's
  /// message was or will be shown. [morningOf] is the hour of the reminder on a
  /// given day.
  factory HarvestPlan.from(
    List<HarvestReminder> reminders, {
    required Map<String, int> told,
    required DateTime now,
    required DateTime Function(DateTime day) morningOf,
  }) {
    final next = <String, int>{};
    final groups = <DateTime?, List<HarvestReminder>>{};
    var added = 0;
    final today = DateTime.utc(now.year, now.month, now.day);
    for (final reminder in reminders) {
      final day = reminder.harvestDate;
      if (reminder.farmId.isEmpty ||
          DateTime.utc(day.year, day.month, day.day).isBefore(today)) {
        continue;
      }
      final key = keyOf(reminder);
      if (next.containsKey(key)) continue;
      final before = told[key];
      if (before == null) added++;
      if (before != null && before <= now.millisecondsSinceEpoch) {
        next[key] = before;
        continue;
      }
      final morning = morningOf(reminder.remindOn);
      final at = morning.isAfter(now) ? morning : null;
      next[key] = (at ?? now).millisecondsSinceEpoch;
      (groups[at] ??= []).add(reminder);
    }
    return HarvestPlan(
      messages: [
        for (final MapEntry(key: at, value: farms) in groups.entries)
          HarvestMessage(at: at, farms: farms),
      ],
      told: next,
      added: added,
    );
  }

  final List<HarvestMessage> messages;
  final Map<String, int> told;

  /// Harvests heard of for the first time.
  final int added;

  static String keyOf(HarvestReminder reminder) {
    final day = reminder.harvestDate;
    return '${reminder.farmId}|${day.year}-${day.month}-${day.day}';
  }

  /// What is still true after every waiting message was taken back.
  static Map<String, int> shown(Map<String, int> told, DateTime now) => {
        for (final MapEntry(:key, :value) in told.entries)
          if (value <= now.millisecondsSinceEpoch) key: value,
      };
}
