import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/enums.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/balanced_text.dart';
import '../../../shared/widgets/day_ring.dart';
import '../../../shared/widgets/shine_buttons.dart';
import 'today.dart';

/// Today at a glance: the ring, what is left, and the one button that matters.
class DayCard extends StatelessWidget {
  const DayCard({
    super.key,
    required this.today,
    required this.hasFarms,
    required this.onStart,
    required this.onAddFarm,
  });

  final Today today;
  final bool hasFarms;

  /// Starts or continues the visit to the first farm in [Today.toVisit].
  final VoidCallback onStart;
  final VoidCallback onAddFarm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final next = today.toVisit.firstOrNull;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.15 ||
        MediaQuery.sizeOf(context).width < 340;

    final title = !hasFarms
        ? l10n.noFarmsAssignedYet
        : next == null
            ? l10n.allFarmsVisited
            : l10n.farmsToVisitCount(today.toVisit.length);
    final lines = [
      if (!hasFarms) l10n.noFarmsAssignedHint,
      if (hasFarms && today.done > 0) l10n.visitedTodayCount(today.done),
      if (next != null) l10n.nextFarmIs(next.name),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: AppColors.leaf,
          shape: AppTheme.shape(AppSpacing.radiusXl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: BalancedText(
                            title,
                            style: text.headlineSmall
                                ?.copyWith(color: Colors.white),
                          ),
                        ),
                        for (final line in lines)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: Text(
                              line,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyLarge
                                  ?.copyWith(color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (today.total > 0) ...[
                    const SizedBox(width: AppSpacing.lg),
                    DayRing(
                      done: today.done,
                      total: today.total,
                      size: large ? 84 : 112,
                      semanticLabel:
                          l10n.dayRingLabel(today.done, today.total),
                      child: Text(
                        '${today.done}/${today.total}',
                        textScaler: TextScaler.noScaling,
                        style: (large ? text.titleMedium : text.titleLarge)
                            ?.copyWith(color: Colors.white),
                      ),
                    ),
                  ],
                ],
              ),
              if (next != null || !hasFarms) ...[
                const SizedBox(height: AppSpacing.xl),
                ShinePrimaryButton(
                  onLeaf: true,
                  icon: next == null
                      ? Icons.add_location_alt_rounded
                      : Icons.play_arrow_rounded,
                  label: next == null
                      ? l10n.onboardFarm
                      : next.status == FarmVisitStatus.ongoing
                          ? l10n.continueVisit
                          : l10n.startVisit,
                  onPressed: next == null ? onAddFarm : onStart,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
