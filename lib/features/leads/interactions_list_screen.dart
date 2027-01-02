import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/interaction.dart';
import '../../shared/providers/admin_data.dart';
import '../../shared/providers/farm_data.dart';
import '../../shared/utils/contact_launcher.dart';
import '../../shared/utils/date_text.dart';
import '../../shared/utils/enum_l10n.dart';
import '../../shared/utils/interaction_timeline_label.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/bottom_action.dart';
import '../../shared/widgets/call_button.dart';
import '../../shared/widgets/choice_row.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/not_on_yet.dart';
import '../../shared/widgets/quiet_refresh.dart';
import '../../shared/widgets/saved_notice.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_sheet.dart';
import '../../shared/widgets/stat_tile.dart';
import '../../shared/widgets/user_avatar.dart';
import 'lead_people.dart';
import 'lead_words.dart';

/// Farmers who may join: the ones who are ready on top, with a call one tap
/// away. An executive sees their own, an admin those of the whole team.
class InteractionsListScreen extends ConsumerStatefulWidget {
  const InteractionsListScreen({super.key, this.by});

  /// Only the leads this person added, until somebody else is chosen.
  final String? by;

  @override
  ConsumerState<InteractionsListScreen> createState() =>
      _InteractionsListScreenState();
}

class _InteractionsListScreenState
    extends ConsumerState<InteractionsListScreen> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  InteractionStatus? _filter;
  late String? _by = widget.by;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(leadsProvider.notifier).ensure());
      if (ref.read(leadPeopleProvider).isAdmin) {
        unawaited(ref.read(teamProvider.notifier).ensure());
      }
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(leadsProvider.notifier).refresh();

  void _add() => unawaited(context.push(AppRoutes.interactionNew));

  void _open(FarmerInteraction lead) => unawaited(
        context.push(
          AppRoutes.interactionEdit.replaceFirst(':id', lead.id),
          extra: lead,
        ),
      );

  /// New results start from the top.
  void _narrow(VoidCallback change) {
    setState(change);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Everybody who added a lead, the person looking first.
  Future<void> _choosePerson(List<FarmerInteraction> all) async {
    final l10n = context.l10n;
    final people = ref.read(leadPeopleProvider);
    final counts = <String, int>{};
    for (final lead in all) {
      counts[lead.executiveId] = (counts[lead.executiveId] ?? 0) + 1;
    }
    final ids = [
      for (final id in counts.keys)
        if (id == people.me || people.names.containsKey(id)) id,
    ]..sort((a, b) {
        if (a == people.me || b == people.me) return a == people.me ? -1 : 1;
        return people.names[a]!.compareTo(people.names[b]!);
      });
    final chosen = await showShineSheet<({String? id})>(
      context: context,
      title: l10n.leadWhoAdded,
      builder: (sheet) => Column(
        children: [
          for (final id in [null, ...ids])
            _PersonTile(
              name: id == null
                  ? l10n.leadsOfEverybody
                  : id == people.me
                      ? l10n.you
                      : people.names[id]!,
              photoUrl: people.photos[id],
              everybody: id == null,
              line: l10n.leadCount(id == null ? all.length : counts[id]!),
              selected: id == _by,
              onTap: () => Navigator.pop(sheet, (id: id)),
            ),
        ],
      ),
    );
    if (chosen != null && mounted) _narrow(() => _by = chosen.id);
  }

  bool _found(FarmerInteraction lead) {
    final words = _search.text.trim().toLowerCase();
    if (words.isEmpty) return true;
    final digits = ContactLauncher.digitsOnly(words);
    return lead.farmerName.toLowerCase().contains(words) ||
        lead.landLocation.toLowerCase().contains(words) ||
        (ref.read(leadPeopleProvider).name(lead) ?? '')
            .toLowerCase()
            .contains(words) ||
        (digits.length >= 3 &&
            ContactLauncher.digitsOnly(lead.phoneNumber).contains(digits));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(leadsProvider);
    final people = ref.watch(leadPeopleProvider);
    final everybody = saved.data ?? const <FarmerInteraction>[];
    final all = [
      for (final lead in everybody)
        if (_by == null || lead.executiveId == _by) lead,
    ];
    final person = _by == people.me ? l10n.you : people.names[_by];
    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          title: l10n.interactions,
          subtitle: saved.caption(
            loading: l10n.loading,
            loaded: [
              if (person != null) person,
              l10n.leadCount(all.length),
            ].join(' · '),
          ),
          leading: const BackButton(),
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
              if (saved.isFirstLoad || everybody.isNotEmpty)
                SliverFloatingHeader(
                  child: _controls(everybody, all, people),
                ),
              if (saved.isFirstLoad)
                const SliverToBoxAdapter(child: _LeadsSkeleton())
              else
                ..._leads(everybody, all, people, saved.error),
            ],
          ),
        ),
      ),
      // An empty list has its own button in the middle of the page.
      bottomNavigationBar: everybody.isEmpty
          ? null
          : BottomAction(
              child: ShinePrimaryButton(
                label: l10n.recordInteractionButton,
                icon: Icons.add_rounded,
                onPressed: _add,
              ),
            ),
    );
  }

  Widget _controls(
    List<FarmerInteraction> everybody,
    List<FarmerInteraction> all,
    LeadPeople people,
  ) {
    final l10n = context.l10n;
    return ColoredBox(
      color: AppColors.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: ShineSearchBar(
              controller: _search,
              hint: l10n.searchNamePhoneLocation,
              onChanged: (_) => _narrow(() {}),
              filterTooltip: l10n.leadWhoAdded,
              onFilterTap: people.isAdmin
                  ? () => unawaited(_choosePerson(everybody))
                  : null,
              filterActive: _by != null,
            ),
          ),
          ChoiceRow<InteractionStatus?>(
            values: const [null, ...InteractionStatus.values],
            selected: _filter,
            label: (status) {
              if (status == null) return l10n.all;
              final count = all.where((l) => l.status == status).length;
              final name = status.localized(l10n);
              return count == 0 ? name : '$name $count';
            },
            onSelected: (status) => _narrow(() => _filter = status),
          ),
        ],
      ),
    );
  }

  List<Widget> _leads(
    List<FarmerInteraction> everybody,
    List<FarmerInteraction> all,
    LeadPeople people,
    Object? error,
  ) {
    final l10n = context.l10n;
    Widget fill(Widget child) =>
        SliverFillRemaining(hasScrollBody: false, child: child);

    if (everybody.isEmpty) {
      // Older servers know the address, and answer that it cannot be read.
      final tooOld = people.isAdmin &&
          error != null &&
          (NotOnYet.isWhy(error) ||
              const {403, 405}.contains(errorStatus(error)));
      if (tooOld) {
        return [
          fill(NotOnYet(title: l10n.leadsNotOn, onRetry: _refresh)),
        ];
      }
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
                  icon: Icons.person_add_alt_1_rounded,
                  title: l10n.noInteractions,
                  subtitle: l10n.logConversationsWithFarmers,
                  action: ShinePrimaryButton(
                    label: l10n.recordInteractionButton,
                    icon: Icons.add_rounded,
                    onPressed: _add,
                  ),
                ),
        ),
      ];
    }

    final groups = [
      for (final status in InteractionStatus.values)
        if (_filter == null || _filter == status)
          (
            status,
            [
              for (final lead in all)
                if (lead.status == status && _found(lead)) lead,
            ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
          ),
    ].where((group) => group.$2.isNotEmpty);
    if (groups.isEmpty) {
      return [
        fill(
          ShineEmptyState(
            icon: Icons.search_off_rounded,
            title: l10n.noLeadsFound,
            subtitle: l10n.tryAdjustingFilters,
            action: ShineSecondaryButton(
              label: l10n.clearFilters,
              onPressed: () => _narrow(() {
                _search.clear();
                _filter = null;
                _by = null;
              }),
            ),
          ),
        ),
      ];
    }
    return [
      for (final (status, leads) in groups) ...[
        SliverToBoxAdapter(
          child: SectionHeader(title: status.localized(l10n)),
        ),
        SliverToBoxAdapter(
          child: RowGroup(
            indent: AppSpacing.lg,
            children: [
              for (final lead in leads)
                _LeadRow(
                  key: ValueKey(lead.id),
                  lead: lead,
                  by: people.line(l10n, lead),
                  onTap: () => _open(lead),
                ),
            ],
          ),
        ),
      ],
      const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
    ];
  }
}

class _LeadRow extends StatelessWidget {
  const _LeadRow({
    super.key,
    required this.lead,
    required this.by,
    required this.onTap,
  });

  final FarmerInteraction lead;

  /// Who added it, for an admin.
  final String? by;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.lg,
                  children: [
                    UserAvatar(name: lead.farmerName),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lead.farmerName,
                            style: text.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          for (final line in [
                            lead.landLocation,
                            leadLand(l10n, lead),
                          ])
                            Text(
                              line,
                              style: text.bodyMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          Text(
                            l10n.planningTimelineLabel(
                              interactionTimelineLabel(
                                  context, lead.plannedTimeline),
                              shortDay(context, lead.createdAt),
                            ),
                            style: text.bodySmall,
                          ),
                          if (by != null)
                            Text(
                              by!,
                              style: text.bodySmall?.copyWith(
                                color: AppColors.leaf,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (lead.phoneNumber.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.lg),
            child: CallButton(name: lead.farmerName, phone: lead.phoneNumber),
          ),
      ],
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.name,
    required this.photoUrl,
    required this.everybody,
    required this.line,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String? photoUrl;
  final bool everybody;
  final String line;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: 64,
        contentPadding: EdgeInsets.zero,
        horizontalTitleGap: AppSpacing.lg,
        selected: selected,
        selectedColor: AppColors.ink,
        leading: everybody
            ? const TintIcon(icon: Icons.groups_rounded, size: 48)
            : UserAvatar(name: name, photoUrl: photoUrl),
        title: Text(name, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(line),
        trailing: selected
            ? const Icon(Icons.check_rounded, color: AppColors.leaf)
            : null,
        onTap: onTap,
      );
}

class _LeadsSkeleton extends StatelessWidget {
  const _LeadsSkeleton();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ShineShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xxl,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: SkeletonLine(style: text.titleLarge, width: 160),
          ),
          RowGroup(
            indent: AppSpacing.lg,
            children: [
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonLine(style: text.titleMedium, width: 144),
                      SkeletonLine(style: text.bodyMedium, width: 176),
                      SkeletonLine(style: text.bodyMedium, width: 112),
                      SkeletonLine(style: text.bodySmall, width: 168),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
