import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/farm_mark.dart';
import '../../../shared/widgets/status_chip.dart';

/// The top of a farm page: its land, how big it is, and how it is doing.
class FarmIdentity extends StatelessWidget {
  const FarmIdentity({super.key, required this.farm});

  final Farm farm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final plants = farm.plantCount ?? 0;
    final grows = [
      farm.crop.trim(),
      if (plants > 0) l10n.plantsCount(plants).replaceAll(' ', '\u00A0'),
    ].where((s) => s.isNotEmpty).join(' · ');
    final wait = farm.isInVisitCooldown ? farm.daysUntilNextVisit : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FarmMark(
            farmId: farm.id,
            name: farm.name,
            boundary: farm.boundary,
            photoUrl: farm.photoUrls.firstOrNull,
            size: 72,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (farm.totalAcres > 0)
                  Text(
                    l10n.acresLabel(formatAcres(farm.totalAcres)),
                    style: text.titleLarge,
                  ),
                if (grows.isNotEmpty) Text(grows, style: text.bodyMedium),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    StatusChip(status: farm.status),
                    if (farm.healthStatus != null)
                      HealthBadge(status: farm.healthStatus!),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  wait != null
                      ? l10n.nextVisitInDays(wait < 1 ? 1 : wait)
                      : farm.lastVisited != null
                          ? l10n.lastVisitDate(
                              shortDay(context, farm.lastVisited!),
                            )
                          : l10n.notVisitedYet,
                  style: text.labelMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
