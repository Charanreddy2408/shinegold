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
import '../../../shared/providers/back_home_provider.dart';
import '../../../shared/providers/farm_data.dart';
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
import '../../../shared/widgets/farm_graphs.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/glass_board.dart';
import '../../../shared/widgets/greeting_header.dart';
import '../../../shared/widgets/link_row.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/saved_page.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../executives/admin_executive_profile_screen.dart';
import '../farmers/farmers_screen.dart';
import '../farms/farms_by_state_screen.dart';
import '../farms/india_farm_map.dart';
import '../nearby/nearby_card.dart';
import '../password_reset/admin_password_reset_screen.dart';
import '../profile/account_button.dart';

/// The company at a glance. Every number here is counted, none is a guess.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  static const _shown = 3;

  /// While the list of states is open. See [_openStates].
  bool _marksStay = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(farmsProvider.notifier).ensure());
      unawaited(ref.read(adminStatsProvider.notifier).ensure());
      unawaited(ref.read(adminWeekProvider.notifier).ensure());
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
        ref.read(adminWeekProvider.notifier).refresh(),
      ]);

  void _open(Widget page) =>
      unawaited(Navigator.of(context).push(adminPageRoute<void>(page)));

  /// The list of states holds the same farms, further down. Their pictures
  /// would fall through the page on the way there and back.
  Future<void> _openStates() async {
    final page = adminPageRoute<void>(const FarmsByStateScreen());
    setState(() => _marksStay = true);
    unawaited(Navigator.of(context).push(page));
    await page.completed;
    if (mounted) setState(() => _marksStay = false);
  }

  void _switchTab(int index) =>
      ref.read(adminTabIndexProvider.notifier).state = index;

  void _openFarms(QuickFarmFilter filter) {
    // All the farms the number stood for, whatever was chosen there before.
    ref.read(backHomeProvider.notifier).state++;
    ref.read(adminFarmFilterProvider.notifier).state = filter;
    _switchTab(1);
  }

  void _openHarvests(DateTime month) {
    ref.read(harvestMonthProvider.notifier).state = HarvestMonth(month);
    _switchTab(3);
  }

  @override
  Widget build(BuildContext context) {
    // Only what changes the whole page. Each part below looks after its own, so
    // one answer does not make everything again.
    final all = ref.watch(farmsProvider.select((s) => s.data));
    final isFirstLoad = ref.watch(farmsProvider.select((s) => s.isFirstLoad));
    final name = ref.watch(currentUserProvider.select((u) => u?.name)) ?? '';
    final header = BrandGreetingHeader(
      name: name,
      corner: const AccountButton(),
    );
    if (all == null && !isFirstLoad) {
      final farms = ref.watch(farmsProvider);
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
    return AppBackground.hero(
      header: header,
      hero: Consumer(builder: (_, ref, __) => _board(ref, all)),
      hillsBehind: 110,
      onRefresh: _refresh,
      maxWidth: 1120,
      inTurn: all == null,
      sheet: all == null
          ? const [_Skeleton()]
          : [
              Consumer(
                builder: (_, ref, __) => SavedNotice(
                  saved: ref.watch(farmsProvider),
                  onRetry: _refresh,
                ),
              ),
              if (all.isNotEmpty)
                HeroMode(enabled: !_marksStay, child: const NearbyCard()),
              Consumer(builder: (_, ref, __) => _needsYou(ref, all)),
              const SizedBox(height: AppSpacing.xs),
              if (all.isEmpty)
                _firstFarm()
              else
                TwoColumns(
                  left: [
                    FarmStatusCard(all, _openFarms),
                    CropLandCard(all),
                    Consumer(builder: (_, ref, __) => _states(ref, all)),
                  ],
                  right: [
                    HarvestsAheadCard(all, onOpen: _openHarvests),
                    FarmHealthCard(all),
                    Consumer(builder: (_, ref, __) => _team(ref)),
                  ],
                ),
            ],
    );
  }

  /// Everything the company counts, each number opening its own list.
  Widget _board(WidgetRef ref, List<Farm>? farms) {
    final l10n = context.l10n;
    final savedStats = ref.watch(adminStatsProvider);
    final stats = savedStats.data;
    final noFarms = farms == null;
    final noStats = savedStats.isFirstLoad;
    final week = ref.watch(adminWeekProvider).data;
    final now = DateTime.now();
    double? count(bool Function(Farm farm) test) =>
        farms?.where(test).length.toDouble();
    return GlassBoard(
      main: [
        Reading(
          icon: Icons.fact_check_rounded,
          label: l10n.finishedVisits,
          value: stats?.totalVisits.toDouble(),
          waiting: noStats,
          thisWeek: week?.totalVisits ?? 0,
          color: AppColors.chart5,
        ),
        Reading(
          icon: Icons.landscape_rounded,
          label: l10n.totalAcres,
          value: farms?.fold<double>(0, (sum, f) => sum + f.totalAcres),
          waiting: noFarms,
          write: formatAcres,
          color: AppColors.chart2,
          onTap: _openStates,
        ),
      ],
      company: [
        Reading(
          icon: Icons.eco_rounded,
          label: l10n.navFarms,
          value: farms?.length.toDouble(),
          waiting: noFarms,
          color: AppColors.chart1,
          onTap: () => _openFarms(QuickFarmFilter.all),
        ),
        Reading(
          icon: Icons.agriculture_rounded,
          label: l10n.farmers,
          value: stats?.farmersOnboarded.toDouble(),
          waiting: noStats,
          color: AppColors.chart4,
          onTap: () => _open(const FarmersScreen()),
        ),
        Reading(
          icon: Icons.badge_rounded,
          label: l10n.executives,
          value: stats?.totalExecutives.toDouble(),
          waiting: noStats,
          color: AppColors.chart3,
          onTap: () => _switchTab(2),
        ),
      ],
      ahead: [
        Reading(
          icon: Icons.directions_walk_rounded,
          label: l10n.farmsToVisit,
          value: count((f) => f.needsVisit),
          waiting: noFarms,
          color: AppColors.chart5,
          onTap: () => _openFarms(QuickFarmFilter.toVisit),
        ),
        Reading(
          icon: Icons.event_available_rounded,
          label: l10n.harvestSoon,
          value: count((f) => harvestIsSoon(f, now)),
          waiting: noFarms,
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

  Widget _needsYou(WidgetRef ref, List<Farm> farms) {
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
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.needsYou),
        RowGroup(
          children: [
            if (toCheck.isNotEmpty)
              LinkRow(
                icon: Icons.account_balance_wallet_rounded,
                title: l10n.paymentsToCheck(toCheck.length),
                line: rupees(
                  toCheck.fold(0, (sum, p) => sum + p.payment.amount),
                ),
                onTap: () => unawaited(context.push(AppRoutes.storePayments)),
              ),
            if (owed.isNotEmpty)
              LinkRow(
                icon: Icons.currency_rupee_rounded,
                title: l10n.pickupsToPay(owed.length),
                line: rupees(owed.fold(0, (sum, p) => sum + p.amount)),
                onTap: () => unawaited(context.push(AppRoutes.procurement)),
              ),
            if (resets > 0)
              LinkRow(
                icon: Icons.lock_reset_rounded,
                title: l10n.passwordRequestsWaiting(resets),
                line: l10n.waitingForApproval,
                onTap: () => _open(const AdminPasswordResetScreen()),
              ),
            if (alone > 0)
              LinkRow(
                icon: Icons.person_add_alt_1_rounded,
                title: l10n.farmsWithoutExecutive(alone),
                line: l10n.tapToAssign,
                onTap: () => _openFarms(QuickFarmFilter.unassigned),
              ),
          ],
        ),
      ],
    );
  }

  Widget _states(WidgetRef ref, List<Farm> farms) {
    final l10n = context.l10n;
    final map = ref.watch(indiaMapProvider).valueOrNull;
    final groups = map?.group(farms);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: ShineCard(
        onTap: _openStates,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Text(l10n.farmsByState, style: text.titleMedium),
            // The room is kept while the outlines are read.
            SizedBox(
              height: 256,
              child: map == null || groups == null
                  ? null
                  : IndiaFarmMap(map: map, groups: groups),
            ),
            for (final (state, list) in (groups ?? const []).take(_shown))
              Row(
                children: [
                  Expanded(
                    child: Text(
                      state ?? l10n.placeUnknown,
                      style: text.bodyMedium,
                    ),
                  ),
                  Text('${list.length}', style: text.titleSmall),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// Who is out there most, longest bar first.
  Widget _team(WidgetRef ref) {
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

/// The first cards of the page in grey: the farms around you, how all farms
/// stand, and the harvests ahead. Same places as the real ones.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => const ShineShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RowsSkeleton(count: 3),
            SizedBox(height: AppSpacing.xs),
            TwoColumns(
              left: [ChartSkeleton.ring()],
              right: [ChartSkeleton.columns()],
            ),
          ],
        ),
      );
}
