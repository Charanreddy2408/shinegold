import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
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
import '../../../shared/utils/distance_format.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/refresh_mark.dart';
import '../../../shared/widgets/stat_tile.dart';
import 'admin_nearby_farms_screen.dart';

/// The farms around the admin, following them as they travel. Always there:
/// with nothing close it names the nearest farm, and without a position it
/// offers to turn location on.
class NearbyCard extends ConsumerStatefulWidget {
  const NearbyCard({super.key});

  @override
  ConsumerState<NearbyCard> createState() => _NearbyCardState();
}

class _NearbyCardState extends ConsumerState<NearbyCard> {
  static const _shown = 3;

  /// How long the card says that it has just looked.
  static const _justNow = Duration(seconds: 6);

  /// Set by the button, so a fix that came by itself says nothing.
  bool _asked = false;
  bool _fresh = false;
  bool _inSettings = false;
  Timer? _freshFor;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onResume: () {
        if (!_inSettings) return;
        _inSettings = false;
        unawaited(_locate());
      },
    );
  }

  @override
  void dispose() {
    _life.dispose();
    _freshFor?.cancel();
    super.dispose();
  }

  Future<bool> _locate() async {
    _freshFor?.cancel();
    setState(() {
      _asked = true;
      _fresh = false;
    });
    await ref.read(locationProvider.notifier).requestLocation();
    if (!mounted) return false;
    final found = ref.read(locationProvider).problem == null;
    setState(() => _fresh = found);
    if (found) {
      _freshFor = Timer(_justNow, () {
        if (mounted) setState(() => _fresh = false);
      });
    }
    return found;
  }

  /// Some of it can only be put right in the phone's own settings. The card
  /// looks again when the person comes back from there.
  Future<void> _putRight(LocationProblem? problem) async {
    final open = switch (problem) {
      LocationProblem.off => Geolocator.openLocationSettings,
      LocationProblem.blocked => Geolocator.openAppSettings,
      _ => null,
    };
    if (open == null || kIsWeb) {
      await _locate();
      return;
    }
    _inSettings = true;
    _inSettings = await open().catchError((Object _) => false);
  }

  @override
  Widget build(BuildContext context) {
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
    final problem = location.problem;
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
              const TintIcon(icon: Icons.near_me_rounded, size: 48),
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
                      _asked && location.loading
                          ? l10n.locating
                          : _fresh
                              ? l10n.updatedJustNow
                              : [
                                  l10n.withinKmRadius(radius),
                                  if (near.fromHome) l10n.measuredFromHome,
                                  if (at != null)
                                    DateFormat.jm(locale).format(at),
                                ].join(' · '),
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              if (live) const _LivePill(),
              RefreshMark(busy: location.loading, onRefresh: _locate),
            ],
          ),
        ),
        if (!near.hasPlace)
          location.loading
              ? const _Locating()
              : _problem(problem)
        else if (_asked && problem != null && !location.loading)
          _problem(problem),
        if (near.hasPlace && near.farms.isEmpty)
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

  static String _km(Farm farm) => formatKm(farm.distanceKm!);

  Widget _problem(LocationProblem? problem) {
    final l10n = context.l10n;
    return _Say(
      switch (problem) {
        null => l10n.turnOnLocationForNearest,
        LocationProblem.off => l10n.locationIsOff,
        LocationProblem.notAllowed ||
        LocationProblem.blocked =>
          l10n.locationNotAllowed,
        LocationProblem.notFound => l10n.locationNotFound,
      },
      action: TextButton(
        onPressed: () => unawaited(_putRight(problem)),
        child: Text(
          problem == LocationProblem.notFound ? l10n.retry : l10n.turnOnLabel,
        ),
      ),
    );
  }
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
