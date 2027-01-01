import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/nearby_farms_provider.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/stat_tile.dart';
import 'admin_nearby_farms_screen.dart';

/// The farms around the admin, following them as they travel. Always there:
/// with nothing close it names the nearest farm, and without a position it
/// offers to turn location on.
class NearbyCard extends ConsumerWidget {
  const NearbyCard({super.key});

  static const _shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final near = ref.watch(nearbyFarmsProvider);
    final location = ref.watch(locationProvider);
    final at = location.position?.timestamp.toLocal();
    final locale = Localizations.localeOf(context).toLanguageTag();
    const radius = '${NearbyFarms.radiusKm}';
    // With large text the name of the card needs the room.
    final live = location.hasFix && !isCramped(context);
    final closest = near.closest;
    final shown = near.farms.isNotEmpty
        ? near.farms.take(_shown).toList()
        : [if (closest != null) closest];

    return RowGroup(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              const SizedBox(
                width: 48,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TintIcon(
                    icon: Icons.near_me_rounded,
                    color: AppColors.chart3,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(l10n.nearbyFarms, style: text.titleMedium),
                    ),
                    Text(
                      [
                        l10n.withinKmRadius(radius),
                        if (near.fromHome) l10n.measuredFromHome,
                        if (at != null) DateFormat.jm(locale).format(at),
                      ].join(' · '),
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              if (live) const _LivePill(),
              IconButton(
                tooltip: l10n.refresh,
                onPressed: location.loading ? null : () => _locate(ref),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        if (!near.hasPlace)
          location.loading
              ? const _Locating()
              : _Say(
                  l10n.turnOnLocationForNearest,
                  action: TextButton(
                    onPressed: () => _locate(ref),
                    child: Text(l10n.turnOnLabel),
                  ),
                )
        else if (near.farms.isEmpty)
          _Say(
            closest == null
                ? l10n.noFarmsWithinKmLocation(radius)
                : l10n.noFarmsClosestAway(radius, _km(closest)),
          ),
        for (final farm in shown)
          FarmRow(
            id: farm.id,
            name: farm.name,
            farm: farm,
            line: farm.crop,
            trailing: l10n.kmShort(_km(farm)),
            onTouch: () => preloadFarm(ref, farm.id),
            onTap: () => unawaited(
              context.push(AppRoutes.farmDetail.replaceFirst(':id', farm.id)),
            ),
          ),
        if (near.farms.length > _shown)
          SizedBox(
            height: AppSpacing.touchTarget,
            child: TextButton(
              onPressed: () => unawaited(
                Navigator.of(context).push(
                  adminPageRoute<void>(const AdminNearbyFarmsScreen()),
                ),
              ),
              child: Text(l10n.showAllCount(near.farms.length)),
            ),
          ),
      ],
    );
  }

  static String _km(Farm farm) => farm.distanceKm!.toStringAsFixed(1);

  void _locate(WidgetRef ref) =>
      unawaited(ref.read(locationProvider.notifier).requestLocation());
}

/// The position is the phone's own, and it is followed.
class _LivePill extends StatelessWidget {
  const _LivePill();

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const ShapeDecoration(
          shape: StadiumBorder(),
          color: AppColors.leafSoft,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [
              const DecoratedBox(
                decoration: ShapeDecoration(
                  shape: CircleBorder(),
                  color: AppColors.chart1,
                ),
                child: SizedBox.square(dimension: 8),
              ),
              Text(
                context.l10n.live,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: AppColors.leaf),
              ),
            ],
          ),
        ),
      );
}

class _Say extends StatelessWidget {
  const _Say(this.words, {this.action});

  final String words;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          action == null ? AppSpacing.lg : AppSpacing.xs,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                words,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            if (action != null) action!,
          ],
        ),
      );
}

class _Locating extends StatelessWidget {
  const _Locating();

  @override
  Widget build(BuildContext context) => Semantics(
        label: context.l10n.locating,
        child: const ShineShimmer(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: SkeletonBone(height: 40, radius: AppSpacing.radiusMd),
          ),
        ),
      );
}
