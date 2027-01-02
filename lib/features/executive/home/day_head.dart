import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/balanced_text.dart';
import '../../../shared/widgets/day_ring.dart';
import 'today.dart';

/// What the executive's glass opens with: how many farms are left today, and
/// the logo's ring with one ray for each.
class DayHead extends StatelessWidget {
  const DayHead({super.key, required this.today, required this.hasFarms});

  /// Null while the farms are on their way for the first time.
  final Today? today;
  final bool hasFarms;

  /// A phone where the day has to make room for its button.
  static bool isShort(BuildContext context) =>
      MediaQuery.sizeOf(context).height < 700;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final today = this.today;
    final short = isShort(context);
    final ring = short ? 64.0 : 88.0;
    final title = short ? text.titleLarge : text.headlineMedium;
    if (today == null) {
      return ShineShimmer(
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SkeletonLine(style: title, width: 168),
              ),
            ),
            SkeletonBone(height: ring, width: ring, radius: ring / 2),
          ],
        ),
      );
    }
    final line = !hasFarms
        ? l10n.noFarmsAssignedHint
        : today.done > 0
            ? l10n.visitedTodayCount(today.done)
            : null;
    return Row(
      spacing: AppSpacing.lg,
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Semantics(
                header: true,
                child: BalancedText(
                  !hasFarms
                      ? l10n.noFarmsAssignedYet
                      : today.toVisit.isEmpty
                          ? l10n.allFarmsVisited
                          : l10n.farmsToVisitCount(today.toVisit.length),
                  style: title,
                ),
              ),
              if (line != null) Text(line, style: text.bodyMedium),
            ],
          ),
        ),
        if (today.total > 0)
          DayRing(
            done: today.done,
            total: today.total,
            size: ring,
            semanticLabel: l10n.dayRingLabel(today.done, today.total),
            // Room for a few hundred farms inside the ring.
            child: SizedBox(
              width: ring / 2,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${today.done}/${today.total}',
                  textScaler: TextScaler.noScaling,
                  style: text.titleMedium,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
