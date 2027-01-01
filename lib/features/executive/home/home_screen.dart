import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/executive.dart';
import '../../../data/models/farm.dart';
import '../../../data/models/pickup.dart';
import '../../../data/models/visit.dart';
import '../../procurement/widgets/pickup_section.dart';
import '../../../shared/providers/procurement_data.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/executive_tab_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/greeting_header.dart';
import '../../../shared/widgets/link_row.dart';
import '../../../shared/widgets/sky_field.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/stat_tile.dart';
import 'day_card.dart';
import 'today.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _shown = 4;

  bool _allOnboarded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(farmsProvider.notifier).ensure());
      unawaited(ref.read(myVisitsProvider.notifier).ensure());
      unawaited(ref.read(executiveDashboardProvider.notifier).ensure());
    });
  }

  Future<void> _refresh() => Future.wait([
        ref.read(farmsProvider.notifier).refresh(),
        ref.read(myVisitsProvider.notifier).refresh(),
        ref.read(executiveDashboardProvider.notifier).refresh(),
        ref.read(pickupsProvider.notifier).refresh(),
      ]);

  void _openFarm(String id) =>
      unawaited(context.push(AppRoutes.farmDetail.replaceFirst(':id', id)));

  Future<void> _startVisit(Farm farm) async {
    final done = await context.push<bool>(
      AppRoutes.checkin.replaceFirst(':farmId', farm.id),
    );
    if (done == true && mounted) bumpAppRefresh(ref);
  }

  Today _today(List<Farm> farms) => Today.from(
        farms: farms,
        visits: ref.watch(myVisitsProvider).data ?? const [],
        queued: ref.watch(queuedVisitsProvider),
        now: DateTime.now(),
      );

  @override
  Widget build(BuildContext context) {
    // The next few farms are ready before they are tapped.
    ref.listen(farmsProvider.select((s) => s.data), (_, farms) {
      if (farms == null) return;
      for (final farm in _nextFew(farms)) {
        preloadFarm(ref, farm.id);
      }
    });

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
    final today = all == null ? null : _today(all);
    return AppBackground.hero(
      header: header,
      onRefresh: _refresh,
      hero: today == null
          ? const HeroSkeleton()
          : DayCard(
              today: today,
              hasFarms: all!.isNotEmpty,
              onStart: (farm) => unawaited(_startVisit(farm)),
              onOpen: (farm) => _openFarm(farm.id),
              onAddFarm: () => switchExecutiveTab(ref, 3),
            ),
      sheet: today == null ? const [_HomeSkeleton()] : _content(all!, today),
    );
  }

  Iterable<Farm> _nextFew(List<Farm> farms) =>
      Today.from(farms: farms, now: DateTime.now()).toVisit.take(3);

  List<Widget> _content(List<Farm> farms, Today today) {
    final l10n = context.l10n;
    final queued = ref.watch(queuedVisitsProvider).length;
    final dashboard = ref.watch(executiveDashboardProvider).data;
    final listed = {for (final f in today.toVisit.take(_shown)) f.id};
    final byId = {for (final f in farms) f.id: f};
    final hasPickups = ref.watch(
      pickupsProvider.select(
        (saved) =>
            saved.data?.any((p) => p.stage == PickupStage.planned) ?? false,
      ),
    );

    return [
      SavedNotice(saved: ref.watch(farmsProvider), onRetry: _refresh),
      _tiles(farms, dashboard),
      if (queued > 0) ...[
        const SizedBox(height: AppSpacing.lg),
        RowGroup(
          children: [
            LinkRow(
              icon: Icons.cloud_upload_rounded,
              color: AppColors.chart4,
              title: l10n.visitsWaitingToSend(queued),
              line: l10n.visitsWaitingHint,
              onTap: () => switchExecutiveTab(ref, 2),
            ),
          ],
        ),
      ],
      // A single one is already on its card above.
      if (today.toVisit.length > 1) ...[
        SectionHeader(
          title: l10n.farmsToVisit,
          trailing: today.toVisit.length > _shown
              ? TextButton(
                  onPressed: () => switchExecutiveTab(ref, 1),
                  child: Text(l10n.seeAll),
                )
              : null,
        ),
        RowGroup(
          children: [
            for (final farm in today.toVisit.take(_shown))
              FarmRow(
                id: farm.id,
                name: farm.name,
                farm: farm,
                line: farm.lastVisited == null
                    ? l10n.notVisitedYet
                    : l10n.lastVisitDate(shortDay(context, farm.lastVisited!)),
                trailing: farm.distanceKm == null
                    ? ''
                    : l10n.kmShort(farm.distanceKm!.toStringAsFixed(1)),
                onTouch: () => preloadFarm(ref, farm.id),
                onTap: () => _openFarm(farm.id),
              ),
          ],
        ),
      ],
      const PickupSection(openOnly: true, most: 2),
      _weeks(),
      if (today.harvestSoon.isNotEmpty) ...[
        SectionHeader(title: l10n.harvestNextTwoWeeks),
        RowGroup(
          children: [
            for (final farm in today.harvestSoon.take(_shown))
              FarmRow(
                id: farm.id,
                name: farm.name,
                farm: farm,
                line: farm.crop,
                trailing: shortDay(context, farm.harvestDate),
                hero: !listed.contains(farm.id),
                onTouch: () => preloadFarm(ref, farm.id),
                onTap: () => _openFarm(farm.id),
              ),
          ],
        ),
      ],
      const SizedBox(height: AppSpacing.xxl),
      RowGroup(
        children: [
          LinkRow(
            icon: Icons.storefront_rounded,
            color: AppColors.chart2,
            title: l10n.storeTitle,
            line: l10n.storeLine,
            onTap: () => unawaited(context.push(AppRoutes.store)),
          ),
          LinkRow(
            icon: Icons.forum_rounded,
            color: AppColors.chart3,
            title: l10n.interactions,
            line: l10n.recordConversations,
            onTap: () => unawaited(context.push(AppRoutes.interactions)),
          ),
          // With a pickup ahead, its own section above leads there.
          if (!hasPickups)
            LinkRow(
              icon: Icons.local_shipping_rounded,
              color: AppColors.chart1,
              title: l10n.procurement,
              line: l10n.procurementLine,
              onTap: () => unawaited(context.push(AppRoutes.procurement)),
            ),
        ],
      ),
      if (dashboard != null && dashboard.onboardedFarms.isNotEmpty)
        ..._onboarded(dashboard, byId),
    ];
  }

  Widget _tiles(List<Farm> farms, ExecutiveDashboard? dashboard) {
    final l10n = context.l10n;
    final visits = ref.watch(myVisitsProvider).data ?? const [];
    return StatGrid(
      children: [
        StatTile(
          icon: Icons.eco_rounded,
          label: l10n.navFarms,
          value: farms.length.toDouble(),
          color: AppColors.chart1,
          onTap: () => switchExecutiveTab(ref, 1),
        ),
        StatTile(
          icon: Icons.landscape_rounded,
          label: l10n.totalAcres,
          value: farms.fold(0, (sum, f) => sum + f.totalAcres),
          write: formatAcres,
          color: AppColors.chart2,
        ),
        StatTile(
          icon: Icons.directions_walk_rounded,
          label: l10n.finishedVisits,
          value: visits
              .where((v) => v.status == VisitStatus.completed)
              .length
              .toDouble(),
          color: AppColors.chart5,
          onTap: () => switchExecutiveTab(ref, 2),
        ),
        StatTile(
          icon: Icons.add_location_alt_rounded,
          label: l10n.onboarded,
          value: (dashboard?.onboardedFarmsCount ?? 0).toDouble(),
          color: AppColors.chart3,
          onTap: () => switchExecutiveTab(ref, 3),
        ),
      ],
    );
  }

  /// Finished visits, week by week. Left out until there is one to show.
  Widget _weeks() {
    final weeks = TrendSpan.weeks.starts(DateTime.now()).skip(2).toList();
    final counts = List<double>.filled(weeks.length, 0);
    for (final visit in ref.watch(myVisitsProvider).data ?? const <Visit>[]) {
      if (visit.status != VisitStatus.completed) continue;
      final at = (visit.endedAt ?? visit.startedAt).toLocal();
      final week = weeks.lastIndexWhere((start) => !at.isBefore(start));
      if (week >= 0) counts[week]++;
    }
    if (counts.every((n) => n == 0)) return const SizedBox.shrink();
    final day =
        DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag());
    return ChartCard(
      title: context.l10n.visitsEachWeek,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xxl,
        AppSpacing.lg,
        0,
      ),
      child: ColumnChart(
        labels: [for (final week in weeks) day.format(week)],
        series: [counts],
        colors: const [AppColors.chart5],
        onTap: (_) => switchExecutiveTab(ref, 2),
      ),
    );
  }

  List<Widget> _onboarded(
    ExecutiveDashboard dashboard,
    Map<String, Farm> byId,
  ) {
    final l10n = context.l10n;
    final all = dashboard.onboardedFarms;
    final shown = _allOnboarded ? all : all.take(3).toList();
    return [
      SectionHeader(
        title: l10n.farmsYouOnboarded,
        subtitle: l10n.farmsAndAcres(
          dashboard.onboardedFarmsCount,
          formatAcres(dashboard.onboardedAcresTotal),
        ),
      ),
      RowGroup(
        children: [
          for (final farm in shown)
            FarmRow(
              id: farm.farmId,
              name: farm.farmName,
              farm: byId[farm.farmId],
              line: farm.crop,
              trailing: farm.totalAcres > 0
                  ? l10n.acresLabel(formatAcres(farm.totalAcres))
                  : '',
              hero: false,
              onTouch: () => preloadFarm(ref, farm.farmId),
              onTap: () => _openFarm(farm.farmId),
            ),
          if (all.length > shown.length)
            TextButton(
              onPressed: () => setState(() => _allOnboarded = true),
              child: Text(l10n.showAllCount(all.length)),
            ),
        ],
      ),
    ];
  }
}

/// Same shapes and heights as the loaded page, so nothing moves.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) => ShineShimmer(
        child: Column(
          children: [
            StatGrid(
              children: [
                for (var i = 0; i < 4; i++)
                  const SkeletonBone(height: 152, radius: AppSpacing.radiusLg),
              ],
            ),
            const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: SkeletonBone(height: 291, radius: AppSpacing.radiusLg),
            ),
          ],
        ),
      );
}
