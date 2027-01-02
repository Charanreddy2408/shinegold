import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../data/models/visit.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/executive_tab_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/procurement_data.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/farm_graphs.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/glass_board.dart';
import '../../../shared/widgets/greeting_header.dart';
import '../../../shared/widgets/link_row.dart';
import '../../../shared/widgets/place_strip.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import 'coming_up.dart';
import 'day_head.dart';
import 'next_visit.dart';
import 'today.dart';

/// The executive's day: how much of it is left, the next farm with everything
/// to do about it, and what is coming up. Built like the admin's dashboard, on
/// one pane of glass, but about today instead of the company.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _shown = 3;

  final _ahead = GlobalKey();
  final _brought = GlobalKey();
  bool _allOnboarded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(farmsProvider.notifier).ensure());
      unawaited(ref.read(myVisitsProvider.notifier).ensure());
      unawaited(ref.read(executiveDashboardProvider.notifier).ensure());
      unawaited(ref.read(pickupsProvider.notifier).ensure());
    });
  }

  Future<void> _refresh() => Future.wait([
        ref.read(farmsProvider.notifier).refresh(),
        ref.read(myVisitsProvider.notifier).refresh(),
        ref.read(executiveDashboardProvider.notifier).refresh(),
        ref.read(pickupsProvider.notifier).refresh(),
      ]);

  void _go(String page) => unawaited(context.push(page));

  void _openFarm(String id) =>
      _go(AppRoutes.farmDetail.replaceFirst(':id', id));

  void _onboard() => _go(AppRoutes.onboardFarm);

  Future<void> _startVisit(Farm farm) async {
    final done = await context.push<bool>(
      AppRoutes.checkin.replaceFirst(':farmId', farm.id),
    );
    if (done == true && mounted) bumpAppRefresh(ref);
  }

  /// Down to the part of this page that a number on the glass stands for.
  void _show(GlobalKey part) {
    final there = part.currentContext;
    if (there == null) return;
    unawaited(
      Scrollable.ensureVisible(
        there,
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.sheet,
        curve: AppMotion.easeOut,
      ),
    );
  }

  Today _today(WidgetRef ref, List<Farm> farms) => Today.from(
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
      final next = Today.from(farms: farms, now: DateTime.now()).toVisit;
      for (final farm in next.take(3)) {
        preloadFarm(ref, farm.id);
      }
    });

    // Only what changes the whole page. Each part below looks after its own, so
    // one answer does not make everything again.
    final all = ref.watch(farmsProvider.select((s) => s.data));
    final isFirstLoad = ref.watch(farmsProvider.select((s) => s.isFirstLoad));
    final name = ref.watch(currentUserProvider.select((u) => u?.name)) ?? '';
    final header = BrandGreetingHeader(name: name);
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
      // A short phone keeps the gold button over the bar.
      hillsBelow: DayHead.isShort(context) ? AppSpacing.lg : 40,
      onRefresh: _refresh,
      maxWidth: 1120,
      inTurn: all == null,
      sheet: all == null
          ? const [_HomeSkeleton()]
          : [
              Consumer(
                builder: (_, ref, __) => SavedNotice(
                  saved: ref.watch(farmsProvider),
                  onRetry: _refresh,
                ),
              ),
              TwoColumns(
                left: [
                  Consumer(builder: (_, ref, __) => _work(ref, all)),
                  Consumer(builder: (_, ref, __) => _weeks(ref)),
                ],
                right: [
                  _places(),
                  HarvestsAheadCard(all),
                  Consumer(builder: (_, ref, __) => _onboarded(ref, all)),
                ],
              ),
            ],
    );
  }

  /// The day on top, and under it what the executive looks after.
  Widget _board(WidgetRef ref, List<Farm>? farms) {
    final l10n = context.l10n;
    final noFarms = farms == null;
    final today = noFarms ? null : _today(ref, farms);
    final visits = ref.watch(myVisitsProvider);
    final dashboard = ref.watch(executiveDashboardProvider);
    final brought = dashboard.data?.onboardedFarmsCount;
    return GlassBoard.day(
      head: DayHead(today: today, hasFarms: farms?.isNotEmpty ?? true),
      company: [
        Reading(
          icon: Icons.eco_rounded,
          label: l10n.navFarms,
          value: farms?.length.toDouble(),
          waiting: noFarms,
          color: AppColors.chart1,
          onTap: () => switchExecutiveTab(ref, 1),
        ),
        Reading(
          icon: Icons.landscape_rounded,
          label: l10n.totalAcres,
          value: farms?.fold<double>(0, (sum, f) => sum + f.totalAcres),
          waiting: noFarms,
          write: formatAcres,
          color: AppColors.chart2,
        ),
        Reading(
          icon: Icons.fact_check_rounded,
          label: l10n.finishedVisits,
          value: visits.data
              ?.where((v) => v.status == VisitStatus.completed)
              .length
              .toDouble(),
          waiting: visits.isFirstLoad,
          color: AppColors.chart5,
          onTap: () => switchExecutiveTab(ref, 2),
        ),
      ],
      ahead: [
        Reading(
          icon: Icons.event_available_rounded,
          label: l10n.harvestSoon,
          value: today?.harvestSoon.length.toDouble(),
          waiting: noFarms,
          color: AppColors.chart6,
          onTap: today == null || today.harvestSoon.isEmpty
              ? null
              : () => _show(_ahead),
        ),
        Reading(
          icon: Icons.add_location_alt_rounded,
          label: l10n.onboardedByYou,
          value: brought?.toDouble(),
          waiting: dashboard.isFirstLoad,
          color: AppColors.chart3,
          onTap: brought == null
              ? null
              : brought == 0
                  ? _onboard
                  : () => _show(_brought),
        ),
      ],
    );
  }

  /// What there is to do: now, when there is signal again, and on which day.
  Widget _work(WidgetRef ref, List<Farm> farms) {
    final l10n = context.l10n;
    final today = _today(ref, farms);
    final queued = ref.watch(queuedVisitsProvider).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (today.toVisit.isNotEmpty)
          NextVisit(
            farms: today.toVisit,
            onStart: (farm) => unawaited(_startVisit(farm)),
            onOpen: (farm) => _openFarm(farm.id),
          )
        else if (farms.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: ShinePrimaryButton(
              icon: Icons.add_location_alt_rounded,
              label: l10n.onboardFarm,
              onPressed: _onboard,
            ),
          ),
        if (queued > 0) ...[
          const SizedBox(height: AppSpacing.lg),
          RowGroup(
            children: [
              LinkRow(
                icon: Icons.cloud_upload_rounded,
                title: l10n.visitsWaitingToSend(queued),
                line: l10n.visitsWaitingHint,
                onTap: () => switchExecutiveTab(ref, 2),
              ),
            ],
          ),
        ],
        ComingUp(
          key: _ahead,
          harvests: today.harvestSoon,
          onOpenFarm: _openFarm,
        ),
      ],
    );
  }

  Widget _places() {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: PlaceStrip(
        places: [
          (
            icon: Icons.storefront_rounded,
            title: l10n.storeTitle,
            onTap: () => _go(AppRoutes.store),
          ),
          (
            icon: Icons.forum_rounded,
            title: l10n.interactions,
            onTap: () => _go(AppRoutes.interactions),
          ),
          (
            icon: Icons.local_shipping_rounded,
            title: l10n.procurement,
            onTap: () => _go(AppRoutes.procurement),
          ),
        ],
      ),
    );
  }

  /// Finished visits, week by week. Left out until there is one to show.
  Widget _weeks(WidgetRef ref) {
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
      trailing:
          counts.last > 0 ? ThisWeekPill(counts.last.round()) : null,
      child: ColumnChart(
        labels: [for (final week in weeks) day.format(week)],
        series: [counts],
        colors: const [AppColors.chart5],
        onTap: (_) => switchExecutiveTab(ref, 2),
      ),
    );
  }

  Widget _onboarded(WidgetRef ref, List<Farm> farms) {
    final dashboard = ref.watch(executiveDashboardProvider).data;
    final all = dashboard?.onboardedFarms ?? const [];
    if (dashboard == null || all.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final byId = {for (final f in farms) f.id: f};
    final shown = _allOnboarded ? all : all.take(_shown).toList();
    return Column(
      key: _brought,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                // The mark on the pile above is the one that flies.
                hero: false,
                onTouch: () => preloadFarm(ref, farm.farmId),
                onTap: () => _openFarm(farm.farmId),
              ),
            if (all.length > shown.length)
              SizedBox(
                height: AppSpacing.touchTarget,
                child: TextButton(
                  onPressed: () => setState(() => _allOnboarded = true),
                  child: Text(l10n.showAllCount(all.length)),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The next farm, its button and what is coming up, in grey. Same places as
/// the real ones, so nothing moves.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) => const ShineShimmer(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              SkeletonBone(height: 96, radius: AppSpacing.radiusLg),
              SkeletonBone(
                height: AppSpacing.buttonHeight,
                radius: AppSpacing.radiusMd,
              ),
              SizedBox(height: AppSpacing.lg),
              SkeletonBone(height: 144, radius: AppSpacing.radiusLg),
            ],
          ),
        ),
      );
}
