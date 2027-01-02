import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/executive.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/back_home_provider.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/list_search.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/search_wider.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/sliver_row_group.dart';
import 'add_executive_sheet.dart';
import 'admin_executive_profile_screen.dart';
import 'team_row.dart';

/// Everyone who visits farms.
class ExecutivesScreen extends ConsumerStatefulWidget {
  const ExecutivesScreen({super.key});

  @override
  ConsumerState<ExecutivesScreen> createState() => _ExecutivesScreenState();
}

class _ExecutivesScreenState extends ConsumerState<ExecutivesScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(teamProvider.notifier).ensure());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(teamProvider.notifier).refresh();

  Future<void> _add() async {
    final created = await showAddExecutiveSheet(context, ref);
    if (created == null || !mounted) return;
    unawaited(_refresh());
    unawaited(ref.read(adminStatsProvider.notifier).refresh());
    final l10n = context.l10n;
    showShineToast(
      context,
      created.employeeId.isEmpty
          ? l10n.executiveCreated
          : l10n.shareIdAndPassword(created.employeeId),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(backHomeProvider, (_, __) => setState(_search.clear));
    final l10n = context.l10n;
    final saved = ref.watch(teamProvider);
    final team = saved.data ?? const <Executive>[];
    final shown = [
      for (final e in team)
        if (matchesListSearch(_search.text, [e.name, e.mobile, e.employeeId]))
          e,
    ];
    final add = ShinePrimaryButton(
      label: l10n.addExecutive,
      icon: Icons.person_add_alt_1_rounded,
      onPressed: _add,
    );
    Widget fill(Widget child) =>
        SliverFillRemaining(hasScrollBody: false, child: child);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground(
        header: PageHeader(
          title: l10n.navTeam,
          subtitle: saved.caption(
              loading: l10n.loading, loaded: l10n.executiveCount(team.length)),
        ),
        child: QuietRefresh(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: SavedNotice(saved: saved, onRetry: _refresh),
              ),
              if (saved.isFirstLoad || team.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: ShineSearchBar(
                      controller: _search,
                      hint: l10n.searchInTeam,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
              if (saved.isFirstLoad)
                const SliverToBoxAdapter(child: PeopleSkeleton())
              else if (saved.data == null)
                fill(
                  ShineEmptyState.error(
                    context: context,
                    message: formatApiError(saved.error!),
                    error: saved.error,
                    onRetry: _refresh,
                  ),
                )
              else if (team.isEmpty)
                fill(
                  ShineEmptyState(
                    icon: Icons.people_rounded,
                    title: l10n.noExecutives,
                    subtitle: l10n.addFirstExecutive,
                    action: add,
                  ),
                )
              else if (shown.isEmpty)
                fill(
                  ShineEmptyState(
                    icon: Icons.search_off_rounded,
                    title: l10n.noMatches,
                    subtitle: l10n.tryDifferentSearch,
                    action: SearchWider(query: _search.text),
                  ),
                )
              else
                SliverRowGroup(
                  itemCount: shown.length,
                  itemBuilder: (context, i) => TeamRow(
                    executive: shown[i],
                    onTap: () => unawaited(
                      Navigator.of(context).push(
                        adminPageRoute<void>(
                          AdminExecutiveProfileScreen(executive: shown[i]),
                        ),
                      ),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.xxl),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: team.isEmpty ? null : BottomAction(child: add),
    );
  }
}

/// A list of people while it loads.
class PeopleSkeleton extends StatelessWidget {
  const PeopleSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ShineShimmer(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxxl),
          child: Column(
            children: [
              for (var i = 0; i < 6; i++)
                const SizedBox(
                  height: 72,
                  child: Row(
                    children: [
                      SkeletonBone(width: 48, height: 48, radius: 24),
                      SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpacing.sm,
                          children: [
                            SkeletonBone(width: 160, height: 16),
                            SkeletonBone(width: 104, height: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
}
