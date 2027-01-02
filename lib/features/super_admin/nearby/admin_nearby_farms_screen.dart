import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/nearby_farms_provider.dart';
import '../../../shared/utils/distance_format.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_card.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/ux_components.dart';

/// Farms close to where the admin is, for a visit on the way.
class AdminNearbyFarmsScreen extends ConsumerStatefulWidget {
  const AdminNearbyFarmsScreen({super.key});

  @override
  ConsumerState<AdminNearbyFarmsScreen> createState() =>
      _AdminNearbyFarmsScreenState();
}

class _AdminNearbyFarmsScreenState
    extends ConsumerState<AdminNearbyFarmsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(farmsProvider.notifier).ensure());
    });
  }

  Future<void> _refresh() => Future.wait([
        ref.read(locationProvider.notifier).requestLocation(),
        ref.read(farmsProvider.notifier).refresh(),
      ]);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(farmsProvider);
    final near = ref.watch(nearbyFarmsProvider);
    final locating = ref.watch(locationProvider.select((l) => l.loading));
    final loading = saved.isFirstLoad || (!near.hasPlace && locating);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground(
        header: PageHeader(
          leading: const BackButton(),
          title: l10n.nearbyFarms,
          subtitle: near.farms.isEmpty
              ? l10n.withinKmRadius('${NearbyFarms.radiusKm}')
              : '${l10n.assignedFarmsCount(near.farms.length)} · '
                  '${l10n.withinKmRadius('${NearbyFarms.radiusKm}')}',
        ),
        child: QuietRefresh(
          onRefresh: _refresh,
          // The place follows by itself. Asking for it again could open the
          // phone's question on the way back in.
          onReturn: ref.read(farmsProvider.notifier).refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: SavedNotice(saved: saved, onRetry: _refresh),
              ),
              if (near.fromHome && !locating)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: FriendlyErrorBanner(
                      message: l10n.measuredFromHome,
                      icon: Icons.home_rounded,
                      actionLabel: l10n.turnOnLabel,
                      isError: false,
                      onRetry: _refresh,
                    ),
                  ),
                ),
              if (loading)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  sliver: SliverList.builder(
                    itemCount: 4,
                    itemBuilder: (_, __) => const FarmCardSkeleton(),
                  ),
                )
              else if (near.farms.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _empty(near, saved.data == null ? saved.error : null),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xxxl,
                  ),
                  sliver: SliverList.builder(
                    itemCount: near.farms.length,
                    itemBuilder: (context, i) {
                      final farm = near.farms[i];
                      return FarmCard(
                        key: ValueKey(farm.id),
                        farm: farm,
                        showTeam: true,
                        onTouch: () => preloadFarm(ref, farm.id),
                        onTap: () => unawaited(
                          context.push(
                            AppRoutes.farmDetail.replaceFirst(':id', farm.id),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty(NearbyFarms near, Object? error) {
    final l10n = context.l10n;
    if (error != null) {
      return ShineEmptyState.error(
        context: context,
        message: formatApiError(error),
        error: error,
        onRetry: _refresh,
      );
    }
    if (!near.hasPlace) {
      return ShineEmptyState(
        icon: Icons.location_off_rounded,
        title: l10n.placeNotKnown,
        subtitle: l10n.turnOnLocationForNearest,
        action: ShinePrimaryButton(
          label: l10n.turnOnLabel,
          icon: Icons.my_location_rounded,
          onPressed: _refresh,
        ),
      );
    }
    const radius = '${NearbyFarms.radiusKm}';
    return ShineEmptyState(
      icon: Icons.near_me_rounded,
      title: l10n.noFarmsNearbyTitle,
      subtitle: near.closestKm == null
          ? l10n.noFarmsWithinKmLocation(radius)
          : l10n.noFarmsClosestAway(
              radius,
              formatKm(near.closestKm!),
            ),
      action: ShineSecondaryButton(
        label: l10n.retry,
        icon: Icons.refresh_rounded,
        onPressed: _refresh,
      ),
    );
  }
}
