import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import 'app_background.dart';
import 'shine_logo.dart';

/// Time-of-day greeting shared by the executive and admin dashboards.
String greetingForTimeOfDay(BuildContext context, [DateTime? now]) {
  final hour = (now ?? DateTime.now()).hour;
  if (hour < 12) return context.l10n.goodMorning;
  if (hour < 17) return context.l10n.goodAfternoon;
  return context.l10n.goodEvening;
}

/// Dashboard header: logo, who is signed in, and today's date.
class BrandGreetingHeader extends StatelessWidget {
  const BrandGreetingHeader({
    super.key,
    required this.name,
    this.date,
    this.corner,
  });

  /// Already-formatted name line, e.g. `G. Muddugangappa` or `Hi, Priya`.
  final String name;
  final DateTime? date;

  /// See [PageHeader.corner].
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final day = DateFormat.MMMEd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(date ?? DateTime.now());
    final greeting = greetingForTimeOfDay(context);

    return PageHeader(
      titleWidget: Row(
        children: [
          const FlyingLogo(size: 56, way: FlyingLogo.home),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? greeting : name,
                  style: text.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  name.isEmpty ? day : '$greeting · $day',
                  style: text.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      corner: corner,
    );
  }
}
