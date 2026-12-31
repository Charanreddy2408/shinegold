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
import '../../../data/models/pending_visit.dart';
import '../../../data/models/visit.dart';
import '../../../shared/providers/executive_tab_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/visit_sync_provider.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/choice_row.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../visits/presentation/widgets/my_visit_rows.dart';

/// The person's own visits, newest day first, with the ones that still have to
/// be sent on top.
class MyVisitsScreen extends ConsumerStatefulWidget {
  const MyVisitsScreen({super.key});

  @override
  ConsumerState<MyVisitsScreen> createState() => _MyVisitsScreenState();
}

class _MyVisitsScreenState extends ConsumerState<MyVisitsScreen> {
  static const _filters = [null, VisitStatus.ongoing, VisitStatus.completed];

  final _search = TextEditingController();
  final _scroll = ScrollController();
  VisitStatus? _filter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(myVisitsProvider.notifier).ensure());
      // Land shapes and photos for the rows.
      unawaited(ref.read(farmsProvider.notifier).ensure());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (ref.read(queuedVisitsProvider).isNotEmpty) await _send();
    await ref.read(myVisitsProvider.notifier).refresh();
  }

  Future<void> _send() async {
    final result = await ref.read(visitSyncCoordinatorProvider).syncNow();
    if (!mounted) return;
    final l10n = context.l10n;
    if (result.synced > 0) {
      showShineToast(context, l10n.visitsSent(result.synced));
    } else if (result.wentOffline) {
      showShineToast(context, l10n.stillOfflineSyncRetryLater, isError: true);
    }
  }

  /// New results start from the top.
  void _narrow(VoidCallback change) {
    setState(change);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _clear() => _narrow(() {
        _search.clear();
        _filter = null;
      });

  bool _named(String farm) =>
      farm.toLowerCase().contains(_search.text.trim().toLowerCase());

  void _open(Visit visit) {
    final finished =
        visit.status == VisitStatus.completed && visit.id.isNotEmpty;
    unawaited(
      context.push(
        finished
            ? AppRoutes.visitDetail.replaceFirst(':id', visit.id)
            : AppRoutes.farmDetail.replaceFirst(':id', visit.farmId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(myVisitsProvider);
    final all = saved.data ?? const <Visit>[];
    final queued = ref.watch(queuedVisitsProvider);
    final farms = {
      for (final f in ref.watch(farmsProvider).data ?? const <Farm>[]) f.id: f,
    };
    final waiting = [
      if (_filter != VisitStatus.ongoing)
        for (final v in queued)
          if (_named(v.farmName)) v,
    ];

    return AppBackground(
      header: PageHeader(
        title: l10n.myVisits,
        subtitle: saved.isFirstLoad
            ? l10n.loading
            : l10n.visitCount(all.length + queued.length),
      ),
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: SavedNotice(
                saved: saved,
                onRetry: () => ref.read(myVisitsProvider.notifier).refresh(),
              ),
            ),
            if (saved.isFirstLoad || all.isNotEmpty || queued.isNotEmpty)
              SliverFloatingHeader(child: _controls(all)),
            if (waiting.isNotEmpty)
              SliverToBoxAdapter(child: _waiting(waiting, farms)),
            ..._visits(saved.isFirstLoad, saved.error, all, waiting, farms),
          ],
        ),
      ),
    );
  }

  Widget _controls(List<Visit> all) {
    final l10n = context.l10n;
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
              hint: l10n.searchByFarmName,
              onChanged: (_) => _narrow(() {}),
            ),
          ),
          ChoiceRow<VisitStatus?>(
            values: _filters,
            selected: _filter,
            label: (status) {
              if (status == null) return l10n.all;
              final name = status == VisitStatus.ongoing
                  ? l10n.ongoing
                  : l10n.visitCompleted;
              final count = all.where((v) => v.status == status).length;
              return count == 0 ? name : '$name $count';
            },
            onSelected: (status) => _narrow(() => _filter = status),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }

  Widget _waiting(List<PendingVisit> visits, Map<String, Farm> farms) {
    final l10n = context.l10n;
    return ValueListenableBuilder<bool>(
      valueListenable: ref.read(visitSyncCoordinatorProvider).isSyncing,
      builder: (context, sending, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: l10n.visitsWaitingToSend(visits.length),
            subtitle: l10n.visitsWaitingHint,
          ),
          RowGroup(
            children: [
              for (final visit in visits)
                WaitingVisitRow(visit: visit, farm: farms[visit.farmId]),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              0,
            ),
            child: ShinePrimaryButton(
              label: l10n.sendNow,
              icon: Icons.cloud_upload_rounded,
              isLoading: sending,
              onPressed: () => unawaited(_send()),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _visits(
    bool loading,
    Object? error,
    List<Visit> all,
    List<PendingVisit> waiting,
    Map<String, Farm> farms,
  ) {
    final l10n = context.l10n;
    Widget fill(Widget child) =>
        SliverFillRemaining(hasScrollBody: false, child: child);

    if (loading) return const [SliverToBoxAdapter(child: MyVisitsSkeleton())];
    if (all.isEmpty) {
      if (error != null) {
        return [
          fill(
            ShineEmptyState.error(
              context: context,
              message: formatApiError(error),
              onRetry: _refresh,
            ),
          ),
        ];
      }
      if (waiting.isNotEmpty) return const [];
      return [
        fill(
          ShineEmptyState(
            icon: Icons.history_rounded,
            title: l10n.noVisitsYet,
            subtitle: l10n.yourFarmVisitsAppearHere,
            action: ShinePrimaryButton(
              label: l10n.farmsToVisit,
              onPressed: () => switchExecutiveTab(ref, 1),
            ),
          ),
        ),
      ];
    }

    final days = _byDay([
      for (final v in all)
        if ((_filter == null || v.status == _filter) && _named(v.farmName)) v,
    ]);
    if (days.isEmpty) {
      if (waiting.isNotEmpty) return const [];
      return [
        fill(
          ShineEmptyState(
            icon: Icons.search_off_rounded,
            title: l10n.noVisitsFound,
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
      SliverPadding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        sliver: SliverList.builder(
          itemCount: days.length,
          itemBuilder: (context, i) {
            final visits = days[i];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(title: dayName(context, visits.first.startedAt)),
                RowGroup(
                  children: [
                    for (final visit in visits)
                      MyVisitRow(
                        key: ValueKey(visit.id),
                        visit: visit,
                        farm: farms[visit.farmId],
                        onTouch: visit.status == VisitStatus.completed
                            ? () => preloadVisit(ref, visit.id)
                            : () => preloadFarm(ref, visit.farmId),
                        onTap: () => _open(visit),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    ];
  }
}

/// Newest day first, and the newest visit first in each day.
List<List<Visit>> _byDay(List<Visit> visits) {
  final sorted = [...visits]
    ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  final days = <List<Visit>>[];
  for (final visit in sorted) {
    final same = days.isNotEmpty &&
        DateUtils.isSameDay(
          days.last.first.startedAt.toLocal(),
          visit.startedAt.toLocal(),
        );
    same ? days.last.add(visit) : days.add([visit]);
  }
  return days;
}
