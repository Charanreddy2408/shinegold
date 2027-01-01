import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/farm.dart';
import '../utils/acres_format.dart';
import '../utils/date_text.dart';
import '../utils/l10n_ext.dart';
import 'animated_loading.dart';
import 'farm_mark.dart';
import 'shine_card.dart';
import 'status_chip.dart';

/// One farm in a list: which farm, where it is, and what it needs.
class FarmCard extends StatelessWidget {
  const FarmCard({
    super.key,
    required this.farm,
    required this.onTap,
    this.onTouch,
    this.showTeam = false,
    this.hero = true,
  });

  final Farm farm;
  final VoidCallback onTap;

  /// Finger down, before the tap lands: the moment to start loading the farm.
  final VoidCallback? onTouch;

  /// Admins also see who the farm is assigned to.
  final bool showTeam;

  /// Off when the same farm is already listed higher on the page.
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final place = [
      farm.location,
      if (farm.farmer.name != '—') farm.farmer.name,
      farm.crop,
    ].firstWhere((s) => s.trim().isNotEmpty, orElse: () => '');
    final facts = [
      if (farm.totalAcres > 0) l10n.acresLabel(formatAcres(farm.totalAcres)),
      if (farm.distanceKm != null)
        l10n.kmAway(farm.distanceKm!.toStringAsFixed(1)),
      // A number never parts from its unit at the end of a line.
    ].map((fact) => fact.replaceAll(' ', '\u00A0')).join(' · ');
    final team = farm.assignedExecutives.length > 1
        ? farm.assignedExecutives.map((e) => e.name).join(', ')
        : farm.assignedExecutiveName;
    final wait = farm.isInVisitCooldown ? farm.daysUntilNextVisit : null;

    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: Listener(
          onPointerDown: onTouch == null ? null : (_) => onTouch!(),
          child: ShineCard(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    FarmMark(
                      farmId: farm.id,
                      name: farm.name,
                      boundary: farm.boundary,
                      photoUrl: farm.photoUrls.firstOrNull,
                      hero: hero,
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            farm.name,
                            style: text.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (place.isNotEmpty)
                            Text(
                              place,
                              style: text.bodyMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (facts.isNotEmpty)
                            Text(facts, style: text.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
                // From here on the whole width of the card, so two chips and
                // two dates stand side by side in every language.
                const SizedBox(height: AppSpacing.lg),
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
                Wrap(
                  spacing: AppSpacing.lg,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (farm.hasHarvestDate)
                      _Line(
                        icon: Icons.event_rounded,
                        label: l10n.harvestDateOnly(
                          shortDay(context, farm.harvestDate),
                        ),
                        strong: true,
                      ),
                    _Line(
                      icon: Icons.history_rounded,
                      label: wait != null
                          ? l10n.nextVisitInDays(wait < 1 ? 1 : wait)
                          : farm.lastVisited != null
                              ? l10n.lastVisitDate(
                                  shortDay(context, farm.lastVisited!),
                                )
                              : l10n.notVisitedYet,
                    ),
                    if (showTeam && team.isNotEmpty)
                      _Line(icon: Icons.person_rounded, label: team),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A [FarmCard] that is still loading: same lines, same height.
class FarmCardSkeleton extends StatelessWidget {
  const FarmCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ShineShimmer(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: ShineCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SkeletonBone(
                    height: 56,
                    width: 56,
                    radius: AppSpacing.radiusMd,
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonLine(style: text.titleMedium, width: 160),
                        SkeletonLine(style: text.bodyMedium, width: 140),
                        SkeletonLine(style: text.bodyMedium, width: 120),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const SkeletonBone(height: 28, width: 160),
              const SizedBox(height: AppSpacing.sm),
              SkeletonLine(style: text.labelMedium, width: 220),
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.label, this.strong = false});

  final IconData icon;
  final String label;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final color = strong ? AppColors.ink : AppColors.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.xs,
      children: [
        Icon(icon, size: 16, color: color),
        Flexible(
          child: Text(
            label,
            style:
                Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
