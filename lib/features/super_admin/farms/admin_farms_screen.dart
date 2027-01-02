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
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/app_remote_config_provider.dart';
import '../../../shared/providers/back_home_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/utils/enum_l10n.dart';
import '../../../shared/utils/farm_filters.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/choice_row.dart';
import '../../../shared/widgets/farm_card.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';

/// Every farm of the company, with who looks after it.
class AdminFarmsScreen extends ConsumerStatefulWidget {
  const AdminFarmsScreen({super.key});

  @override
  ConsumerState<AdminFarmsScreen> createState() => _AdminFarmsScreenState();
}

class _AdminFarmsScreenState extends ConsumerState<AdminFarmsScreen> {
  static const _filters = [
    QuickFarmFilter.all,
    QuickFarmFilter.toVisit,
    QuickFarmFilter.unassigned,
    QuickFarmFilter.harvestSoon,
    QuickFarmFilter.recentlyVisited,
    QuickFarmFilter.completed,
  ];

  final _search = TextEditingController();
  final _scroll = ScrollController();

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
  void _toTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _choose(QuickFarmFilter filter) =>
      ref.read(adminFarmFilterProvider.notifier).state = filter;

  void _clear() {
    setState(_search.clear);
    _choose(QuickFarmFilter.all);
    _toTop();
  }

  void _create() => unawaited(context.push(AppRoutes.adminCreateFarm));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(farmsProvider);
    final all = saved.data ?? const <Farm>[];
    ref.listen(adminFarmFilterProvider, (_, __) => _toTop());
    ref.listen(backHomeProvider, (_, __) => _clear());
    final query = FarmListQuery(
      text: _search.text,
      filter: ref.watch(adminFarmFilterProvider),
      order: SortOrder.nameAsc,
      recentDays: ref.watch(
        appRemoteConfigProvider.select((c) => c.farmVisitCooldownDays),
      ),
      now: DateTime.now(),
    );

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground(
        header: PageHeader(
          title: l10n.navFarms,
          subtitle: saved.caption(
              loading: l10n.loading,
              loaded: l10n.assignedFarmsCount(all.length)),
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
              if (saved.isFirstLoad || all.isNotEmpty)
                SliverFloatingHeader(child: _controls(all, query)),
              _body(saved.isFirstLoad, saved.error, all, query),
            ],
          ),
        ),
      ),
      // An empty list already offers it in the middle of the page.
      bottomNavigationBar: all.isEmpty
          ? null
          : BottomAction(
              child: ShinePrimaryButton(
                label: l10n.createFarm,
                icon: Icons.add_location_alt_rounded,
                onPressed: _create,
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
              onChanged: (_) {
                setState(() {});
                _toTop();
              },
            ),
          ),
          ChoiceRow<QuickFarmFilter>(
            values: _filters,
            selected: query.filter,
            label: (filter) {
              final name = filter.localized(context.l10n);
              if (filter == QuickFarmFilter.all) return name;
              final count = all.where((f) => query.matches(f, filter)).length;
              return count == 0 ? name : '$name $count';
            },
            onSelected: _choose,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  Widget _body(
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
      return SliverPadding(
        padding: padding,
        sliver: SliverList.builder(
          itemCount: 5,
          itemBuilder: (_, __) => const FarmCardSkeleton(),
        ),
      );
    }
    if (all.isEmpty) {
      return fill(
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
                subtitle: l10n.noFarmsYetAdmin,
                action: ShinePrimaryButton(
                  label: l10n.createFarm,
                  icon: Icons.add_location_alt_rounded,
                  onPressed: _create,
                ),
              ),
      );
    }
    final farms = query.run(all);
    if (farms.isEmpty) {
      return fill(
        ShineEmptyState(
          icon: Icons.search_off_rounded,
          title: l10n.noFarmsFound,
          subtitle: l10n.tryAdjustingFilters,
          action: ShineSecondaryButton(
            label: l10n.clearFilters,
            onPressed: _clear,
          ),
        ),
      );
    }
    return SliverPadding(
      padding: padding,
      sliver: SliverList.builder(
        itemCount: farms.length,
        itemBuilder: (context, index) {
          final farm = farms[index];
          return FarmCard(
            key: ValueKey(farm.id),
            farm: farm,
            showTeam: true,
            onTouch: () => preloadFarm(ref, farm.id),
            onTap: () => unawaited(
              context.push(AppRoutes.farmDetail.replaceFirst(':id', farm.id)),
            ),
          );
        },
      ),
    );
  }
}
