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
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/india_map.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/greeting_header.dart';
import '../../../shared/widgets/link_row.dart';
import '../../../shared/widgets/ring_card.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../executives/admin_executive_profile_screen.dart';
import '../executives/team_row.dart';
import '../farmers/farmers_screen.dart';
import '../farms/farms_by_state_screen.dart';
import '../farms/india_farm_map.dart';
import '../nearby/admin_nearby_farms_screen.dart';
import '../password_reset/admin_password_reset_screen.dart';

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
    });
  }

  Future<void> _refresh() => Future.wait([
        ref.read(farmsProvider.notifier).refresh(),
        ref.read(adminStatsProvider.notifier).refresh(),
        ref.read(teamProvider.notifier).refresh(),
        ref.read(passwordResetsProvider.notifier).refresh(),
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

    return AppBackground(
      header: BrandGreetingHeader(name: name),
      child: farms.isFirstLoad
          ? const _Skeleton()
          : farms.data == null
              ? ShineEmptyState.error(
                  context: context,
                  message: formatApiError(farms.error!),
                  onRetry: _refresh,
                )
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
                    children: [
                      SavedNotice(saved: farms, onRetry: _refresh),
                      _visits(farms.data!),
                      ..._needsYou(farms.data!),
                      ..._numbers(farms.data!),
                      ..._nearby(),
                      ..._states(farms.data!),
                      ..._team(),
                    ],
                  ),
                ),
    );
  }

  Widget _visits(List<Farm> farms) {
    final l10n = context.l10n;
    final waiting = farms.where((f) => f.needsVisit).length;
    final done = farms.length - waiting;
    return RingCard(
      title: farms.isEmpty
          ? l10n.noFarmsAssignedYet
          : waiting == 0
              ? l10n.allFarmsVisited
              : l10n.farmsToVisitCount(waiting),
      lines: [
        farms.isEmpty
            ? l10n.noFarmsYetAdmin
            : l10n.farmsUpToDate(done, farms.length),
      ],
      done: done,
      total: farms.length,
      ringLabel: l10n.farmsUpToDate(done, farms.length),
      button: farms.isEmpty
          ? (
              Icons.add_location_alt_rounded,
              l10n.createFarm,
              () => unawaited(context.push(AppRoutes.adminCreateFarm)),
            )
          : waiting == 0
              ? null
              : (
                  Icons.arrow_forward_rounded,
                  l10n.seeFarmsToVisit,
                  () => _openFarms(QuickFarmFilter.toVisit),
                ),
    );
  }

  List<Widget> _needsYou(List<Farm> farms) {
    final l10n = context.l10n;
    final resets = (ref.watch(passwordResetsProvider).data ?? const [])
        .where((r) => r.isPending)
        .length;
    final alone = farms.where((f) => f.hasNoExecutive).length;
    if (resets == 0 && alone == 0) return const [];
    return [
      SectionHeader(title: l10n.needsYou),
      RowGroup(
        children: [
          if (resets > 0)
            LinkRow(
              icon: Icons.lock_reset_rounded,
              color: AppColors.warning,
              title: l10n.passwordRequestsWaiting(resets),
              line: l10n.waitingForApproval,
              onTap: () => _open(const AdminPasswordResetScreen()),
            ),
          if (alone > 0)
            LinkRow(
              icon: Icons.person_add_alt_1_rounded,
              color: AppColors.warning,
              title: l10n.farmsWithoutExecutive(alone),
              line: l10n.tapToAssign,
              onTap: () => _openFarms(QuickFarmFilter.unassigned),
            ),
        ],
      ),
    ];
  }

  List<Widget> _numbers(List<Farm> farms) {
    final l10n = context.l10n;
    final stats = ref.watch(adminStatsProvider).data;
    final acres = farms.fold<double>(0, (sum, f) => sum + f.totalAcres);
    return [
      SectionHeader(title: l10n.inNumbers),
      RowGroup(
        indent: AppSpacing.lg,
        children: [
          _NumberRow(
            label: l10n.navFarms,
            line: l10n.acresLabel(formatAcres(acres)),
            value: farms.length,
            onTap: () => _openFarms(QuickFarmFilter.all),
          ),
          if (stats != null) ...[
            _NumberRow(
              label: l10n.farmers,
              value: stats.farmersOnboarded,
              onTap: () => _open(const FarmersScreen()),
            ),
            _NumberRow(
              label: l10n.executives,
              value: stats.totalExecutives,
              onTap: () => _switchTab(2),
            ),
            _NumberRow(label: l10n.finishedVisits, value: stats.totalVisits),
          ],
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

  List<Widget> _states(List<Farm> farms) {
    if (farms.isEmpty) return const [];
    final l10n = context.l10n;
    final map = ref.watch(indiaMapProvider).valueOrNull;
    final groups = map?.group(farms);
    return [
      SectionHeader(title: l10n.farmsByState),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: ShineCard(
          padding: EdgeInsets.zero,
          onTap: () => _open(const FarmsByStateScreen()),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                // The room is kept while the outlines are read.
                SizedBox(
                  height: 240,
                  child: map == null || groups == null
                      ? null
                      : IndiaFarmMap(map: map, groups: groups),
                ),
                Text(
                  [
                    if (groups != null)
                      for (final (state, list) in groups.take(_shown))
                        '${state ?? l10n.placeUnknown} ${list.length}',
                    if ((groups?.length ?? 0) > _shown)
                      '+${groups!.length - _shown}',
                  ].join(' · '),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _team() {
    final l10n = context.l10n;
    final team = ref.watch(teamProvider).data ?? const <Executive>[];
    if (team.isEmpty) return const [];
    return [
      SectionHeader(
        title: l10n.fieldTeam,
        trailing: team.length > _shown
            ? TextButton(
                onPressed: () => _switchTab(2),
                child: Text(l10n.seeAll),
              )
            : null,
      ),
      RowGroup(
        children: [
          for (final executive in team.take(_shown))
            TeamRow(
              executive: executive,
              onTap: () => _open(
                AdminExecutiveProfileScreen(executive: executive),
              ),
            ),
        ],
      ),
    ];
  }
}

/// What is counted on the left, the count on the right.
class _NumberRow extends StatelessWidget {
  const _NumberRow({
    required this.label,
    required this.value,
    this.line,
    this.onTap,
  });

  final String label;
  final String? line;
  final int value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: ListTile(
        minTileHeight: 64,
        contentPadding: const EdgeInsetsDirectional.only(
          start: AppSpacing.lg,
          end: AppSpacing.md,
        ),
        title: Text(label, style: text.titleMedium),
        subtitle: line == null ? null : Text(line!),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            Text('$value', style: text.titleLarge),
            // Keeps the numbers in one column on the row that opens nothing.
            if (onTap == null)
              const SizedBox(width: 24)
            else
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Same shapes and heights as the loaded page, so nothing moves.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => ShineShimmer(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          children: const [
            SizedBox(height: AppSpacing.sm),
            SkeletonBone(height: 224, radius: AppSpacing.radiusXl),
            SizedBox(height: AppSpacing.xxl),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SkeletonBone(width: 140, height: 20),
            ),
            SizedBox(height: AppSpacing.lg),
            SkeletonBone(height: 270, radius: AppSpacing.radiusLg),
          ],
        ),
      );
}
