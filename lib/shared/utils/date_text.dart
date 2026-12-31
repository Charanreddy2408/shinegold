import 'package:flutter/widgets.dart';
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

/// How old saved data is: `Updated just now`, `Updated 5 min ago`.
String updatedAgo(BuildContext context, DateTime at, {DateTime? now}) {
  final age = (now ?? DateTime.now()).difference(at);
  final l10n = context.l10n;
  if (age.inMinutes < 1) return l10n.updatedJustNow;
  if (age.inHours < 1) return l10n.updatedMinutesAgo(age.inMinutes);
  if (age.inDays < 1) return l10n.updatedHoursAgo(age.inHours);
  return l10n.updatedOn(shortDay(context, at));
}
