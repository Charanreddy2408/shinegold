import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/app_remote_config_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/back_home_provider.dart';
import '../../../shared/providers/executive_tab_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/utils/enum_l10n.dart';
import '../../../shared/utils/farm_filters.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/location_coords.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/choice_row.dart';
import '../../../shared/widgets/farm_card.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../../shared/widgets/ux_components.dart';

class FarmsScreen extends ConsumerStatefulWidget {
  const FarmsScreen({super.key});

  @override
  ConsumerState<FarmsScreen> createState() => _FarmsScreenState();
}

class _FarmsScreenState extends ConsumerState<FarmsScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  QuickFarmFilter _filter = QuickFarmFilter.all;
  SortOrder _order = SortOrder.nearbyToFarthest;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(farmsProvider.notifier).ensure());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(farmsProvider.notifier).refresh();

  /// New results start from the top.
  void _narrow(VoidCallback change) {
    setState(change);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _clear() => _narrow(() {
        _search.clear();
        _filter = QuickFarmFilter.all;
      });

  Future<void> _chooseOrder() async {
    // Chosen in the sheet and applied only by its button.
    var order = _order;
    final applied = await showShineSheet<bool>(
      context: context,
      title: context.l10n.filters,
      builder: (_) => StatefulBuilder(
        builder: (context, setSheet) => RadioGroup<SortOrder>(
          groupValue: order,
          onChanged: (value) => setSheet(() => order = value ?? order),
          child: Column(
            children: [
              for (final option in SortOrder.values)
                RadioListTile<SortOrder>(
                  value: option,
                  contentPadding: EdgeInsets.zero,
                  title: Text(_orderLabel(option)),
                ),
            ],
          ),
        ),
      ),
      footer: (sheet) => ShinePrimaryButton(
        label: context.l10n.apply,
        onPressed: () => Navigator.pop(sheet, true),
      ),
    );
    if (applied != true || !mounted || order == _order) return;
    _narrow(() => _order = order);
  }

  String _orderLabel(SortOrder order) => switch (order) {
        SortOrder.nearbyToFarthest => context.l10n.sortNearby,
        SortOrder.farthestToNearby => context.l10n.sortFarthest,
        SortOrder.nameAsc => context.l10n.sortName,
      };

  @override
  Widget build(BuildContext context) {
    ref.listen(backHomeProvider, (_, __) => _clear());
    final l10n = context.l10n;
    final saved = ref.watch(farmsProvider);
    final all = saved.data ?? const <Farm>[];
    final query = FarmListQuery(
      text: _search.text,
      filter: _filter,
      order: _order,
      queued: {for (final v in ref.watch(queuedVisitsProvider)) v.farmId},
      recentDays: ref.watch(
        appRemoteConfigProvider.select((c) => c.farmVisitCooldownDays),
      ),
      now: DateTime.now(),
    );

    return AppBackground(
      header: PageHeader(
        title: l10n.navFarms,
        subtitle: saved.caption(
            loading: l10n.loading, loaded: l10n.assignedFarmsCount(all.length)),
        trailing: IconButton(
          tooltip: l10n.nearbyUnassignedFarms,
          onPressed: () => unawaited(context.push(AppRoutes.farmInvitations)),
          icon: const Icon(Icons.explore_outlined),
        ),
      ),
      child: QuietRefresh(
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: SavedNotice(saved: saved, onRetry: _refresh),
            ),
            // Leaves with the list and comes back on the first scroll up.
            if (saved.isFirstLoad || all.isNotEmpty)
              SliverFloatingHeader(child: _controls(all, query)),
            ..._body(saved.isFirstLoad, saved.error, all, query),
          ],
        ),
      ),
    );
  }

  Widget _controls(List<Farm> all, FarmListQuery query) {
    return ColoredBox(
      color: AppColors.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: ShineSearchBar(
              controller: _search,
              hint: context.l10n.searchFarmFarmerMobile,
              onChanged: (_) => _narrow(() {}),
              onFilterTap: _chooseOrder,
              filterActive: _order != SortOrder.nearbyToFarthest,
            ),
          ),
          ChoiceRow<QuickFarmFilter>(
            values: [
              for (final filter in QuickFarmFilter.values)
                if (filter != QuickFarmFilter.unassigned) filter,
            ],
            selected: _filter,
            label: (filter) => _chipLabel(filter, all, query),
            onSelected: (filter) => _narrow(() => _filter = filter),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  /// The count says whether a filter is worth opening.
  String _chipLabel(
    QuickFarmFilter filter,
    List<Farm> all,
    FarmListQuery query,
  ) {
    final name = filter.localized(context.l10n);
    if (filter == QuickFarmFilter.all) return name;
    final count = all.where((f) => query.matches(f, filter)).length;
    return count == 0 ? name : '$name $count';
  }

  List<Widget> _body(
    bool loading,
    Object? error,
    List<Farm> all,
    FarmListQuery query,
  ) {
    final l10n = context.l10n;
    const padding = EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.xs,
      AppSpacing.lg,
      AppSpacing.lg,
    );
    Widget fill(Widget child) =>
        SliverFillRemaining(hasScrollBody: false, child: child);

    if (loading) {
      return [
        SliverPadding(
          padding: padding,
          sliver: SliverList.builder(
            itemCount: 5,
            itemBuilder: (_, __) => const FarmCardSkeleton(),
          ),
        ),
      ];
    }
    if (all.isEmpty) {
      return [
        fill(
          error != null
              ? ShineEmptyState.error(
                  context: context,
                  message: formatApiError(error),
                  error: error,
                  onRetry: _refresh,
                )
              : ShineEmptyState(
                  icon: Icons.eco_rounded,
                  title: l10n.noFarmsAssignedYet,
                  subtitle: l10n.noFarmsAssignedHint,
                  action: ShinePrimaryButton(
                    label: l10n.onboardFarm,
                    icon: Icons.add_location_alt_rounded,
                    onPressed: () => switchExecutiveTab(ref, 3),
                  ),
                ),
        ),
      ];
    }

    final farms = query.run(all);
    if (farms.isEmpty) {
      return [
        fill(
          ShineEmptyState(
            icon: Icons.search_off_rounded,
            title: l10n.noFarmsFound,
            subtitle: l10n.tryAdjustingFilters,
            action: ShineSecondaryButton(
              label: l10n.clearFilters,
              onPressed: _clear,
            ),
          ),
        ),
      ];
    }
    return [
      if (_needsLocation())
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: FriendlyErrorBanner(
              message: l10n.turnOnLocationForNearest,
              icon: Icons.location_off_rounded,
              actionLabel: l10n.turnOnLabel,
              isError: false,
              onRetry: () => unawaited(
                ref.read(locationProvider.notifier).requestLocation(),
              ),
            ),
          ),
        ),
      SliverPadding(
        padding: padding,
        sliver: SliverList.builder(
          itemCount: farms.length,
          itemBuilder: (context, index) {
            final farm = farms[index];
            return FarmCard(
              key: ValueKey(farm.id),
              farm: farm,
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
    ];
  }

  bool _needsLocation() {
    final location = ref.watch(locationProvider);
    return !location.loading &&
        location.failed &&
        !resolveLocationCoords(
          devicePosition: location.position,
          user: ref.watch(currentUserProvider),
        ).hasCoords;
  }
}
