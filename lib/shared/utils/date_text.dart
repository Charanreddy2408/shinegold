import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'l10n_ext.dart';

/// A day in the person's language: `14 Jan`, with the year when it is more than
/// about half a year away.
String shortDay(BuildContext context, DateTime date) {
  final local = date.toLocal();
  final locale = Localizations.localeOf(context).toLanguageTag();
  return local.difference(DateTime.now()).inDays.abs() < 180
      ? DateFormat.MMMd(locale).format(local)
      : DateFormat.yMMMd(locale).format(local);
}

/// A past day as people say it: `Today`, `Yesterday`, then `14 Jan`.
String dayName(BuildContext context, DateTime date) {
  final today = DateUtils.dateOnly(DateTime.now());
  final day = DateUtils.dateOnly(date.toLocal());
  if (day == today) return context.l10n.today;
  if (day == DateUtils.dateOnly(today.subtract(const Duration(hours: 12)))) {
    return context.l10n.yesterday;
  }
  return shortDay(context, date);
}

/// A time of day, `3:43 PM`. The same in every language: the short Kannada and
/// Telugu forms are single letters that nobody reads as morning or evening.
String clockTime(DateTime time) => DateFormat.jm('en').format(time.toLocal());

/// How far a harvest is from today: `Tomorrow`, `In 12 days`, `3 days ago`.
String harvestCountdown(BuildContext context, DateTime date, {DateTime? now}) {
  final days = DateUtils.dateOnly(date.toLocal())
      .difference(DateUtils.dateOnly(now ?? DateTime.now()))
      .inHours;
  // Rounded, so a clock change never turns tomorrow into today.
  final count = (days / 24).round();
  return count >= 0
      ? context.l10n.harvestInDays(count)
      : context.l10n.harvestDaysAgo(-count);
}

/// Time spent: `25 min`, `1 h`, `1 h 10 min`. Empty when it was not measured.
String durationText(BuildContext context, int? minutes) {
  if (minutes == null || minutes <= 0) return '';
  final (hours, rest) = (minutes ~/ 60, minutes % 60);
  if (hours == 0) return context.l10n.minutesCount(rest);
  return rest == 0
      ? context.l10n.hoursCount(hours)
      : context.l10n.hoursMinutesCount(hours, rest);
}

/// How old saved data is: `Updated just now`, `Updated 5 min ago`.
String updatedAgo(BuildContext context, DateTime at, {DateTime? now}) {
  final age = (now ?? DateTime.now()).difference(at);
  final l10n = context.l10n;
  if (age.inMinutes < 1) return l10n.updatedJustNow;
  if (age.inHours < 1) return l10n.updatedMinutesAgo(age.inMinutes);
  if (age.inDays < 1) return l10n.updatedHoursAgo(age.inHours);
  return l10n.updatedOn(shortDay(context, at));
}
