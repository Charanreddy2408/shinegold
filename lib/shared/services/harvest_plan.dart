import '../../data/models/harvest_reminder.dart';

/// One message about the harvest of one farm. Farms never share a message: a
/// farm that is only one name in a list is soon forgotten.
class HarvestMessage {
  const HarvestMessage({required this.at, required this.farm});

  /// Null to say it now: the day of the reminder was over before the phone knew
  /// of the harvest.
  final DateTime? at;
  final HarvestReminder farm;

  /// The phone keeps one message for each number. The same harvest always has
  /// the same one, so a message takes its own place and never that of another.
  int get id {
    var hash = 0x811c9dc5;
    for (final unit in HarvestPlan.keyOf(farm).codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    // Android takes 31 bits. The highest numbers are for messages that are not
    // about a farm.
    return hash & 0x3fffffff;
  }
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
    final messages = <HarvestMessage>[];
    var added = 0;
    final today = DateTime.utc(now.year, now.month, now.day);
    final soonest = [...reminders]
      ..sort((a, b) => a.harvestDate.compareTo(b.harvestDate));
    for (final reminder in soonest) {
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
      messages.add(HarvestMessage(at: at, farm: reminder));
    }
    return HarvestPlan(messages: messages, told: next, added: added);
  }

  /// One for each farm, the soonest harvest first.
  final List<HarvestMessage> messages;
  final Map<String, int> told;

  /// Harvests heard of for the first time.
  final int added;

  /// An iPhone holds 64 waiting messages and drops the rest. Those further away
  /// are set when the app is opened again.
  static const mostWaiting = 60;

  /// What to hand to the phone now.
  List<HarvestMessage> get due => [
        for (final message in messages)
          if (message.at == null) message,
        ...messages.where((message) => message.at != null).take(mostWaiting),
      ];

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
