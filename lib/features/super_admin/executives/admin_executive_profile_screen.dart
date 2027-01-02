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
import '../../../data/models/visit.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/choice_row.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/link_row.dart';
import '../../../shared/widgets/person_photo.dart';
import '../../../shared/widgets/profile_page.dart';
import '../../../shared/widgets/quick_action.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/setting_row.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../visits/presentation/widgets/my_visit_rows.dart';
import '../../../shared/widgets/stat_tile.dart';

/// One executive as the admin sees them: how to reach them, their farms and
/// everything they did.
class AdminExecutiveProfileScreen extends ConsumerStatefulWidget {
  const AdminExecutiveProfileScreen({super.key, required this.executive});

  final Executive executive;

  @override
  ConsumerState<AdminExecutiveProfileScreen> createState() =>
      _AdminExecutiveProfileScreenState();
}

class _AdminExecutiveProfileScreenState
    extends ConsumerState<AdminExecutiveProfileScreen> {
  static const _shown = 4;
  static const _filters = <VisitStatus?>[
    null,
    VisitStatus.completed,
    VisitStatus.ongoing,
  ];

  final _search = TextEditingController();
  final _scroll = ScrollController();
  final _name = GlobalKey();
  VisitStatus? _filter;
  bool _allFarms = false;

  String get _id => widget.executive.id;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(teamProvider.notifier).ensure());
      unawaited(ref.read(farmsProvider.notifier).ensure());
      unawaited(ref.read(executiveVisitsProvider(_id).notifier).ensure());
      unawaited(ref.read(leadsProvider.notifier).ensure());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() => Future.wait([
        ref.read(teamProvider.notifier).refresh(),
        ref.read(farmsProvider.notifier).refresh(),
        ref.read(executiveVisitsProvider(_id).notifier).refresh(),
        ref.read(leadsProvider.notifier).refresh(),
      ]);

  Future<void> _more(Executive person) async {
    final l10n = context.l10n;
    final blocked = person.status == ExecutiveStatus.blocked;
    final chosen = await showShineSheet<bool>(
      context: context,
      title: person.name,
      builder: (sheet) => SettingRow(
        icon: blocked ? Icons.lock_open_rounded : Icons.block_rounded,
        title: blocked ? l10n.unblockExecutive : l10n.blockExecutive,
        value: blocked ? l10n.unblockHint : l10n.blockHint,
        danger: !blocked,
        onTap: () => Navigator.pop(sheet, true),
      ),
    );
    if (chosen == true && mounted) {
      await _setBlocked(person.name, blocked: !blocked, canUndo: true);
    }
  }

  /// Shows the change at once. A refusal brings the old state back.
  Future<void> _setBlocked(
    String name, {
    required bool blocked,
    bool canUndo = false,
  }) async {
    final l10n = context.l10n;
    final status = blocked ? ExecutiveStatus.blocked : ExecutiveStatus.active;
    try {
      await ref.read(teamProvider.notifier).change(
            apply: (team) => [
              for (final e in team)
                e.id == _id ? e.copyWith(status: status) : e,
            ],
            send: () async {
              await ref
                  .read(executiveRepositoryProvider)
                  .setBlocked(_id, blocked: blocked);
              if (!mounted) return;
              showShineToast(
                context,
                blocked
                    ? l10n.executiveBlockedNow(name)
                    : l10n.executiveUnblockedNow(name),
                onUndo: canUndo
                    ? () => unawaited(_setBlocked(name, blocked: !blocked))
                    : null,
              );
            },
          );
    } catch (e) {
      if (!mounted) return;
      showShineToast(
        context,
        l10n.blockNotSaved(name, formatApiError(e)),
        isError: true,
      );
    }
  }

  void _openFarm(String id) =>
      unawaited(context.push(AppRoutes.farmDetail.replaceFirst(':id', id)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final person = ref.watch(
          teamProvider.select(
            (s) => s.data?.where((e) => e.id == _id).firstOrNull,
          ),
        ) ??
        widget.executive;
    final visits = ref.watch(executiveVisitsProvider(_id));
    final farms = ref.watch(farmsProvider).data ?? const <Farm>[];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground.hero(
        header: PageHeader(
          leading: const BackButton(),
          titleWidget: NameInBar(
            name: person.name,
            large: _name,
            scroll: _scroll,
          ),
          trailing: IconButton(
            tooltip: l10n.moreOptions,
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () => unawaited(_more(person)),
          ),
        ),
        controller: _scroll,
        onRefresh: _refresh,
        hero: PersonHead(
          nameKey: _name,
          name: person.name,
          role: '${l10n.fieldExecutive} · ${person.employeeId}',
          line: person.mobile,
          photo: PersonPhoto(
            name: person.name,
            photoUrl: person.profilePhotoUrl,
            radius: 56,
          ),
          mark: person.status == ExecutiveStatus.blocked
              ? ShineTag(
                  label: l10n.blockedLabel,
                  tone: ShineTone.problem,
                  icon: Icons.block_rounded,
                )
              : null,
        ),
        sheet: [
          SavedNotice(saved: visits, onRetry: _refresh),
          if (person.mobile.isNotEmpty) _reach(person),
          _counts(person),
          _farms(farms, person),
          _leads(),
        ],
        sheetSlivers: _visits(visits.isFirstLoad, visits.error, visits.data, {
          for (final f in farms) f.id: f,
        }),
      ),
    );
  }

  Widget _reach(Executive person) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: QuickAction(
                icon: Icons.call_rounded,
                label: l10n.call,
                onTap: () => unawaited(
                  ContactLauncher.callOrSnack(context, person.mobile),
                ),
              ),
            ),
            Expanded(
              child: QuickAction(
                icon: Icons.chat_rounded,
                label: l10n.whatsapp,
                onTap: () => unawaited(
                  ContactLauncher.whatsappOrSnack(
                    context,
                    person.mobile,
                    message: l10n.whatsappGreeting(person.name),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _counts(Executive person) {
    final l10n = context.l10n;
    return StatGrid(
      children: [
        StatTile(
          icon: Icons.directions_walk_rounded,
          label: l10n.finishedVisits,
          value: person.totalVisits.toDouble(),
          color: AppColors.chart1,
        ),
        StatTile(
          icon: Icons.add_location_alt_rounded,
          label: person.onboardedFarmsCount == 0
              ? l10n.onboarded
              : '${l10n.onboarded}\n'
                  '${l10n.acresLabel(formatAcres(person.onboardedAcresTotal))}',
          value: person.onboardedFarmsCount.toDouble(),
          color: AppColors.chart3,
        ),
      ],
    );
  }

  Widget _farms(List<Farm> all, Executive person) {
    final l10n = context.l10n;
    final theirs = farmsOfExecutive(_id, all);
    final shown = _allFarms ? theirs : theirs.take(_shown).toList();
    final acres = theirs.fold<double>(0, (sum, f) => sum + f.totalAcres);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l10n.assignedFarms,
          subtitle: theirs.isEmpty
              ? l10n.noFarmsAssigned
              : l10n.farmsAndAcres(theirs.length, formatAcres(acres)),
        ),
        if (theirs.isNotEmpty)
          RowGroup(
            children: [
              for (final farm in shown)
                FarmRow(
                  id: farm.id,
                  name: farm.name,
                  farm: farm,
                  line: farm.lastVisited == null
                      ? l10n.notVisitedYet
                      : l10n.lastVisitDate(
                          shortDay(context, farm.lastVisited!),
                        ),
                  onTouch: () => preloadFarm(ref, farm.id),
                  onTap: () => _openFarm(farm.id),
                ),
              if (theirs.length > shown.length)
                TextButton(
                  onPressed: () => setState(() => _allFarms = true),
                  child: Text(l10n.showAllCount(theirs.length)),
                ),
            ],
          ),
      ],
    );
  }

  /// The farmers this person hopes to bring in.
  Widget _leads() {
    final l10n = context.l10n;
    final count = ref.watch(
      leadsProvider.select(
        (s) => s.data?.where((lead) => lead.executiveId == _id).length,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: RowGroup(
        children: [
          LinkRow(
            icon: Icons.forum_rounded,
            title: l10n.interactions,
            line: count == null ? null : l10n.leadCount(count),
            onTap: () => unawaited(context.push(AppRoutes.leadsOf(_id))),
          ),
        ],
      ),
    );
  }

  List<Widget> _visits(
    bool loading,
    Object? error,
    List<Visit>? all,
    Map<String, Farm> farms,
  ) {
    final l10n = context.l10n;
    Widget box(Widget child) => SliverToBoxAdapter(child: child);

    if (loading) return [box(const MyVisitsSkeleton())];
    if (all == null) {
      return [
        box(
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxl),
            child: ShineEmptyState.error(
              context: context,
              message: formatApiError(error!),
              error: error,
              onRetry: _refresh,
            ),
          ),
        ),
      ];
    }
    if (all.isEmpty) {
      return [
        box(
          SectionHeader(
            title: l10n.visitHistory,
            subtitle: l10n.executiveHasNoVisits,
          ),
        ),
      ];
    }

    final query = _search.text.trim().toLowerCase();
    final days = visitsByDay([
      for (final v in all)
        if ((_filter == null || v.status == _filter) &&
            v.farmName.toLowerCase().contains(query))
          v,
    ]);
    return [
      box(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: l10n.visitHistory,
              subtitle: l10n.visitCount(all.length),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: ShineSearchBar(
                controller: _search,
                hint: l10n.searchByFarmName,
                onChanged: (_) => setState(() {}),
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
              onSelected: (status) => setState(() => _filter = status),
            ),
          ],
        ),
      ),
      if (days.isEmpty)
        box(
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xxl),
            child: ShineEmptyState(
              icon: Icons.search_off_rounded,
              title: l10n.noVisitsFound,
              subtitle: l10n.tryAdjustingFilters,
              action: ShineSecondaryButton(
                label: l10n.clearFilters,
                onPressed: () => setState(() {
                  _search.clear();
                  _filter = null;
                }),
              ),
            ),
          ),
        )
      else
        SliverList.builder(
          itemCount: days.length,
          itemBuilder: (context, i) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(title: dayName(context, days[i].first.startedAt)),
              RowGroup(
                children: [
                  for (final visit in days[i])
                    MyVisitRow(
                      key: ValueKey(visit.id),
                      visit: visit,
                      farm: farms[visit.farmId],
                      onTouch: visit.status == VisitStatus.completed
                          ? () => preloadVisit(ref, visit.id)
                          : () => preloadFarm(ref, visit.farmId),
                      onTap: () => visit.status == VisitStatus.completed
                          ? unawaited(
                              context.push(
                                AppRoutes.visitDetail
                                    .replaceFirst(':id', visit.id),
                              ),
                            )
                          : _openFarm(visit.farmId),
                    ),
                ],
              ),
            ],
          ),
        ),
    ];
  }
}
