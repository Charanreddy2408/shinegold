import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/executive.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/nearby_farms_provider.dart';
import '../../../shared/providers/procurement_data.dart';
import '../../../shared/providers/store_data.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/farm_filters.dart';
import '../../../shared/utils/india_map.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/greeting_header.dart';
import '../../../shared/widgets/link_row.dart';
import '../../../shared/widgets/sky_field.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/stat_tile.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../executives/admin_executive_profile_screen.dart';
import '../farmers/farmers_screen.dart';
import '../farms/farms_by_state_screen.dart';
import '../farms/india_farm_map.dart';
import '../nearby/admin_nearby_farms_screen.dart';
import '../password_reset/admin_password_reset_screen.dart';
import 'farm_graphs.dart';
import 'growth_hero.dart';

/// The company at a glance. Every number here is counted, none is a guess.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  static const _shown = 3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(farmsProvider.notifier).ensure());
      unawaited(ref.read(adminStatsProvider.notifier).ensure());
      unawaited(ref.read(teamProvider.notifier).ensure());
      unawaited(ref.read(passwordResetsProvider.notifier).ensure());
      unawaited(ref.read(pickupsProvider.notifier).ensure());
      unawaited(ref.read(staffPaymentsProvider.notifier).ensure());
    });
  }

  Future<void> _refresh() => Future.wait([
        ref.read(farmsProvider.notifier).refresh(),
        ref.read(adminStatsProvider.notifier).refresh(),
        ref.read(teamProvider.notifier).refresh(),
        ref.read(passwordResetsProvider.notifier).refresh(),
        ref.read(pickupsProvider.notifier).refresh(),
        ref.read(staffPaymentsProvider.notifier).refresh(),
        for (final span in TrendSpan.values)
          if (ref.read(adminTrendProvider(span).notifier).hasStarted)
            ref.read(adminTrendProvider(span).notifier).refresh(),
      ]);

  void _open(Widget page) =>
      unawaited(Navigator.of(context).push(adminPageRoute<void>(page)));

  void _switchTab(int index) =>
      ref.read(adminTabIndexProvider.notifier).state = index;

  void _openFarms(QuickFarmFilter filter) {
    ref.read(adminFarmFilterProvider.notifier).state = filter;
    _switchTab(1);
  }

  @override
  Widget build(BuildContext context) {
    final farms = ref.watch(farmsProvider);
    final name = ref.watch(currentUserProvider.select((u) => u?.name)) ?? '';
    final header = BrandGreetingHeader(name: name);
    final all = farms.data;
    if (all == null && !farms.isFirstLoad) {
      return AppBackground(
        header: header,
        child: ShineEmptyState.error(
          context: context,
          message: formatApiError(farms.error!),
          error: farms.error,
          onRetry: _refresh,
        ),
      );
    }
    if (all == null) {
      return AppBackground.hero(
        header: header,
        hero: const GrowthHero(),
        onRefresh: _refresh,
        maxWidth: 1120,
        sheet: const [_Skeleton()],
      );
    }
    return AppBackground.hero(
      header: header,
      hero: const GrowthHero(),
      onRefresh: _refresh,
      maxWidth: 1120,
      sheet: [
        SavedNotice(saved: farms, onRetry: _refresh),
        _tiles(all),
        ..._needsYou(all),
        const SizedBox(height: AppSpacing.md),
        if (all.isEmpty)
          _firstFarm()
        else
          TwoColumns(
            left: [
              FarmStatusCard(all, _openFarms),
              CropLandCard(all),
              _states(all),
            ],
            right: [
              HarvestsAheadCard(all, () => _switchTab(3)),
              FarmHealthCard(all),
              _team(),
            ],
          ),
        ..._nearby(),
      ],
    );
  }

  /// Everything the company counts, each number opening its own list.
  Widget _tiles(List<Farm> farms) {
    final l10n = context.l10n;
    final stats = ref.watch(adminStatsProvider).data;
    final acres = farms.fold<double>(0, (sum, f) => sum + f.totalAcres);
    final now = DateTime.now();
    double count(bool Function(Farm farm) test) =>
        farms.where(test).length.toDouble();
    return StatGrid(
      children: [
        StatTile(
          icon: Icons.eco_rounded,
          label: l10n.navFarms,
          value: farms.length.toDouble(),
          color: AppColors.chart1,
          onTap: () => _openFarms(QuickFarmFilter.all),
        ),
        StatTile(
          icon: Icons.landscape_rounded,
          label: l10n.totalAcres,
          value: acres,
          write: formatAcres,
          color: AppColors.chart2,
          onTap: () => _open(const FarmsByStateScreen()),
        ),
        StatTile(
          icon: Icons.agriculture_rounded,
          label: l10n.farmers,
          value: (stats?.farmersOnboarded ?? 0).toDouble(),
          color: AppColors.chart4,
          onTap: () => _open(const FarmersScreen()),
        ),
        StatTile(
          icon: Icons.badge_rounded,
          label: l10n.executives,
          value: (stats?.totalExecutives ?? 0).toDouble(),
          color: AppColors.chart3,
          onTap: () => _switchTab(2),
        ),
        StatTile(
          icon: Icons.directions_walk_rounded,
          label: l10n.farmsToVisit,
          value: count((f) => f.needsVisit),
          color: AppColors.chart5,
          onTap: () => _openFarms(QuickFarmFilter.toVisit),
        ),
        StatTile(
          icon: Icons.event_available_rounded,
          label: l10n.harvestSoon,
          value: count((f) => harvestIsSoon(f, now)),
          color: AppColors.chart6,
          onTap: () => _openFarms(QuickFarmFilter.harvestSoon),
        ),
      ],
    );
  }

  Widget _firstFarm() => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ShineEmptyState(
          icon: Icons.eco_rounded,
          title: context.l10n.noFarmsAssignedYet,
          subtitle: context.l10n.noFarmsYetAdmin,
          action: ShinePrimaryButton(
            icon: Icons.add_location_alt_rounded,
            label: context.l10n.createFarm,
            onPressed: () => unawaited(context.push(AppRoutes.adminCreateFarm)),
          ),
        ),
      );

  List<Widget> _needsYou(List<Farm> farms) {
    final l10n = context.l10n;
    final resets = (ref.watch(passwordResetsProvider).data ?? const [])
        .where((r) => r.isPending)
        .length;
    final alone = farms.where((f) => f.hasNoExecutive).length;
    final owed = (ref.watch(pickupsProvider).data ?? const [])
        .where((p) => p.isOwed)
        .toList();
    final toCheck = (ref.watch(staffPaymentsProvider).data ?? const [])
        .where((p) => p.toCheck)
        .toList();
    if (resets == 0 && alone == 0 && owed.isEmpty && toCheck.isEmpty) {
      return const [];
    }
    return [
      SectionHeader(title: l10n.needsYou),
      RowGroup(
        children: [
          if (toCheck.isNotEmpty)
            LinkRow(
              icon: Icons.account_balance_wallet_rounded,
              color: AppColors.chart3,
              title: l10n.paymentsToCheck(toCheck.length),
              line: rupees(
                toCheck.fold(0, (sum, p) => sum + p.payment.amount),
              ),
              onTap: () => unawaited(context.push(AppRoutes.storePayments)),
            ),
          if (owed.isNotEmpty)
            LinkRow(
              icon: Icons.currency_rupee_rounded,
              color: AppColors.chart2,
              title: l10n.pickupsToPay(owed.length),
              line: rupees(owed.fold(0, (sum, p) => sum + p.amount)),
              onTap: () => unawaited(context.push(AppRoutes.procurement)),
            ),
          if (resets > 0)
            LinkRow(
              icon: Icons.lock_reset_rounded,
              color: AppColors.chart4,
              title: l10n.passwordRequestsWaiting(resets),
              line: l10n.waitingForApproval,
              onTap: () => _open(const AdminPasswordResetScreen()),
            ),
          if (alone > 0)
            LinkRow(
              icon: Icons.person_add_alt_1_rounded,
              color: AppColors.chart4,
              title: l10n.farmsWithoutExecutive(alone),
              line: l10n.tapToAssign,
              onTap: () => _openFarms(QuickFarmFilter.unassigned),
            ),
        ],
      ),
    ];
  }

  List<Widget> _nearby() {
    final l10n = context.l10n;
    final near = ref.watch(nearbyFarmsProvider);
    if (near.farms.isEmpty) return const [];
    return [
      SectionHeader(
        title: l10n.nearbyFarms,
        subtitle: near.fromHome ? l10n.measuredFromHome : null,
        trailing: near.farms.length > _shown
            ? TextButton(
                onPressed: () => _open(const AdminNearbyFarmsScreen()),
                child: Text(l10n.seeAll),
              )
            : null,
      ),
      RowGroup(
        children: [
          for (final farm in near.farms.take(_shown))
            FarmRow(
              id: farm.id,
              name: farm.name,
              farm: farm,
              line: farm.crop,
              trailing: l10n.kmShort(farm.distanceKm!.toStringAsFixed(1)),
              onTouch: () => preloadFarm(ref, farm.id),
              onTap: () => unawaited(
                context.push(AppRoutes.farmDetail.replaceFirst(':id', farm.id)),
              ),
            ),
        ],
      ),
    ];
  }

  Widget _states(List<Farm> farms) {
    final l10n = context.l10n;
    final map = ref.watch(indiaMapProvider).valueOrNull;
    final groups = map?.group(farms);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: SkyField(
          child: OnSky(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => _open(const FarmsByStateScreen()),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.md,
                    children: [
                      Builder(
                        builder: (context) => Text(
                          l10n.farmsByState,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      // The room is kept while the outlines are read.
                      SizedBox(
                        height: 260,
                        child: map == null || groups == null
                            ? null
                            : IndiaFarmMap(
                                map: map,
                                groups: groups,
                                onSky: true,
                              ),
                      ),
                      for (final (state, list)
                          in (groups ?? const []).take(_shown))
                        Row(
                          children: [
                            Expanded(child: Text(state ?? l10n.placeUnknown)),
                            Text('${list.length}'),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Who is out there most, longest bar first.
  Widget _team() {
    final l10n = context.l10n;
    final team = [...ref.watch(teamProvider).data ?? const <Executive>[]]
      ..sort((a, b) => b.totalVisits.compareTo(a.totalVisits));
    if (team.isEmpty) return const SizedBox.shrink();
    final top = team.take(5).toList();
    return ChartCard(
      title: l10n.fieldTeam,
      subtitle: l10n.finishedVisits,
      trailing: team.length > top.length
          ? TextButton(
              onPressed: () => _switchTab(2),
              child: Text(l10n.seeAll),
            )
          : null,
      child: RankBars(
        leading: (i) => UserAvatar(
          name: top[i].name,
          photoUrl: top[i].profilePhotoUrl,
        ),
        parts: [
          for (final executive in top)
            ChartPart(
              label: executive.name,
              value: executive.totalVisits.toDouble(),
              color: AppColors.chart3,
              onTap: () => _open(
                AdminExecutiveProfileScreen(executive: executive),
              ),
            ),
        ],
      ),
    );
  }
}

/// Same shapes and heights as the loaded page, so nothing moves.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => ShineShimmer(
        child: Column(
          children: [
            StatGrid(
              children: [
                for (var i = 0; i < 6; i++)
                  const SkeletonBone(height: 152, radius: AppSpacing.radiusLg),
              ],
            ),
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: SkeletonBone(height: 240, radius: AppSpacing.radiusLg),
            ),
          ],
        ),
      );
}
