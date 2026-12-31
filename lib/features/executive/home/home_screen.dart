import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/executive.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/executive_tab_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/greeting_header.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_empty_state.dart';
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
    // The first position turns "to visit" into "nearest first".
    ref.listen(locationProvider.select((l) => l.position != null), (had, has) {
      if (has && had != true) {
        unawaited(ref.read(farmsProvider.notifier).refresh());
      }
    });
    // The next few farms are ready before they are tapped.
    ref.listen(farmsProvider.select((s) => s.data), (_, farms) {
      if (farms == null) return;
      for (final farm in _nextFew(farms)) {
        preloadFarm(ref, farm.id);
      }
    });

    final farms = ref.watch(farmsProvider);
    final name = ref.watch(currentUserProvider.select((u) => u?.name)) ?? '';

    return AppBackground(
      header: BrandGreetingHeader(name: name),
      child: farms.isFirstLoad
          ? const _HomeSkeleton()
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
                    children: _content(farms.data!),
                  ),
                ),
    );
  }

  Iterable<Farm> _nextFew(List<Farm> farms) =>
      Today.from(farms: farms, now: DateTime.now()).toVisit.take(3);

  List<Widget> _content(List<Farm> farms) {
    final l10n = context.l10n;
    final today = _today(farms);
    final queued = ref.watch(queuedVisitsProvider).length;
    final dashboard = ref.watch(executiveDashboardProvider).data;
    final listed = {for (final f in today.toVisit.take(_shown)) f.id};
    final byId = {for (final f in farms) f.id: f};

    return [
      SavedNotice(saved: ref.watch(farmsProvider), onRetry: _refresh),
      DayCard(
        today: today,
        hasFarms: farms.isNotEmpty,
        onStart: () => unawaited(_startVisit(today.toVisit.first)),
        onAddFarm: () => switchExecutiveTab(ref, 3),
      ),
      if (queued > 0) ...[
        const SizedBox(height: AppSpacing.lg),
        RowGroup(
          children: [
            _LinkRow(
              icon: Icons.cloud_upload_rounded,
              color: AppColors.warning,
              title: l10n.visitsWaitingToSend(queued),
              line: l10n.visitsWaitingHint,
              onTap: () => switchExecutiveTab(ref, 2),
            ),
          ],
        ),
      ],
      if (today.toVisit.isNotEmpty) ...[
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
                    : '${farm.distanceKm!.toStringAsFixed(1)} km',
                onTouch: () => preloadFarm(ref, farm.id),
                onTap: () => _openFarm(farm.id),
              ),
          ],
        ),
      ],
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
          _LinkRow(
            icon: Icons.forum_rounded,
            title: l10n.interactions,
            line: l10n.recordConversations,
            onTap: () => unawaited(context.push(AppRoutes.interactions)),
          ),
        ],
      ),
      if (dashboard != null && dashboard.onboardedFarms.isNotEmpty)
        ..._onboarded(dashboard, byId),
    ];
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
              trailing:
                  farm.totalAcres > 0 ? formatAcresShort(farm.totalAcres) : '',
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

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.title,
    required this.line,
    required this.onTap,
    this.color = AppColors.leaf,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: 72,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        leading: SizedBox.square(dimension: 48, child: Icon(icon, color: color)),
        horizontalTitleGap: AppSpacing.md,
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(line),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      );
}

/// Same shapes and heights as the loaded page, so nothing moves.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShineShimmer(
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
          SkeletonBone(height: 291, radius: AppSpacing.radiusLg),
        ],
      ),
    );
  }
}
