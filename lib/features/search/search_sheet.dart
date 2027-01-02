import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/executive.dart';
import '../../data/models/farm.dart';
import '../../data/models/visit.dart';
import '../../shared/providers/admin_data.dart';
import '../../shared/providers/farm_data.dart';
import '../../shared/utils/date_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/farm_mark.dart';
import '../../shared/widgets/key_hint.dart';
import '../../shared/widgets/saved_notice.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_sheet.dart';
import '../../shared/widgets/user_avatar.dart';
import 'search_match.dart';

/// Something the search sheet can do, such as "Add a farm".
class SearchAction {
  const SearchAction({
    required this.icon,
    required this.label,
    required this.run,
  });

  final IconData icon;
  final String label;
  final VoidCallback run;
}

/// One place to find any farm, farmer, person of the team, visit or action.
/// The team is only searched with [onPerson], for those who may see it.
Future<void> showSearchEverything(
  BuildContext context, {
  required List<SearchAction> actions,
  required bool withVisits,
  String words = '',
  ValueChanged<Executive>? onPerson,
}) async {
  final chosen = await showShineSheet<VoidCallback>(
    context: context,
    title: context.l10n.searchEverything,
    fills: true,
    builder: (_) => _SearchBody(
      actions: actions,
      withVisits: withVisits,
      words: words,
      onPerson: onPerson,
      openPage: (path) => unawaited(context.push(path)),
    ),
  );
  chosen?.call();
}

class _Hit {
  const _Hit({
    required this.leading,
    required this.title,
    this.subtitle,
    required this.open,
    this.touch,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final VoidCallback open;
  final VoidCallback? touch;
}

class _SearchBody extends ConsumerStatefulWidget {
  const _SearchBody({
    required this.actions,
    required this.withVisits,
    required this.words,
    required this.onPerson,
    required this.openPage,
  });

  final List<SearchAction> actions;
  final bool withVisits;

  /// What was already typed elsewhere.
  final String words;
  final ValueChanged<Executive>? onPerson;
  final ValueChanged<String> openPage;

  @override
  ConsumerState<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends ConsumerState<_SearchBody> {
  static const _perGroup = 8;

  late final _query = TextEditingController(text: widget.words);
  final _selectedKey = GlobalKey();
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(farmsProvider.notifier).ensure());
      if (widget.onPerson != null) {
        unawaited(ref.read(teamProvider.notifier).ensure());
      }
      if (widget.withVisits) {
        unawaited(ref.read(myVisitsProvider.notifier).ensure());
      }
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  _Hit _farmHit(Farm farm, {bool byFarmer = false}) => _Hit(
        leading: FarmMark(
          farmId: farm.id,
          name: farm.name,
          boundary: farm.boundary,
          photoUrl: farm.photoUrls.firstOrNull,
          size: 40,
          hero: false,
        ),
        title: byFarmer ? farm.farmer.displayName : farm.name,
        subtitle: [
          if (byFarmer) farm.name,
          if (byFarmer) farm.farmer.mobile else farm.farmer.name,
          if (!byFarmer) farm.location,
        ].where((s) => s.isNotEmpty && s != '—').join(' · '),
        open: () => widget.openPage('/farm/${farm.id}'),
        touch: () => preloadFarm(ref, farm.id),
      );

  _Hit _visitHit(Visit visit) => _Hit(
        leading: const _IconTile(Icons.history_rounded),
        title: visit.farmName,
        subtitle: shortDay(context, visit.startedAt),
        open: () => widget.openPage('/visit/${visit.id}'),
      );

  _Hit _personHit(Executive person) => _Hit(
        leading: UserAvatar(
          name: person.name,
          photoUrl: person.profilePhotoUrl,
          radius: 20,
        ),
        title: person.name,
        subtitle: [person.employeeId, person.mobile]
            .where((s) => s.isNotEmpty)
            .join(' · '),
        open: () => widget.onPerson!(person),
      );

  List<(String, List<_Hit>)> _groups(
    List<Farm> farms,
    List<Executive> team,
    List<Visit> visits,
  ) {
    final l10n = context.l10n;
    final query = _query.text.trim();
    final actions = [
      for (final action in widget.actions)
        if (query.isEmpty || matchScore(query, action.label) > 0)
          _Hit(
            leading: _IconTile(action.icon),
            title: action.label,
            open: action.run,
          ),
    ];
    if (query.isEmpty) {
      return [
        (l10n.navFarms, [for (final f in farms.take(5)) _farmHit(f)]),
        (l10n.actionsLabel, actions),
      ];
    }
    return [
      (
        l10n.navFarms,
        [for (final f in findFarms(farms, query).take(_perGroup)) _farmHit(f)],
      ),
      (
        l10n.farmers,
        [
          for (final f in findFarmers(farms, query).take(_perGroup))
            _farmHit(f, byFarmer: true),
        ],
      ),
      (
        l10n.navTeam,
        [for (final e in findTeam(team, query).take(_perGroup)) _personHit(e)],
      ),
      (
        l10n.navVisits,
        [
          for (final v in findVisits(visits, query).take(_perGroup))
            _visitHit(v),
        ],
      ),
      (l10n.actionsLabel, actions),
    ];
  }

  void _choose(_Hit hit) => Navigator.pop(context, hit.open);

  KeyEventResult _onKey(KeyEvent event, List<_Hit> hits) {
    if (event is KeyUpEvent || hits.isEmpty) return KeyEventResult.ignored;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowUp => -1,
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    setState(() => _selected = (_selected + step) % hits.length);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _selectedKey.currentContext;
      // No scrolling animation: this is keyboard work and must feel instant.
      if (row != null) Scrollable.ensureVisible(row, alignment: 0.5);
    });
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final farms = ref.watch(farmsProvider);
    final visits = widget.withVisits
        ? ref.watch(myVisitsProvider).data ?? const <Visit>[]
        : const <Visit>[];
    final team = widget.onPerson == null
        ? const <Executive>[]
        : ref.watch(teamProvider).data ?? const <Executive>[];
    final groups = _groups(farms.data ?? const [], team, visits)
        .where((g) => g.$2.isNotEmpty)
        .toList();
    final hits = [for (final (_, items) in groups) ...items];
    final selected = hits.isEmpty ? 0 : _selected.clamp(0, hits.length - 1);

    var index = 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Focus(
            canRequestFocus: false,
            onKeyEvent: (_, event) => _onKey(event, hits),
            child: ShineSearchBar(
              controller: _query,
              hint: widget.onPerson == null
                  ? l10n.searchEverythingHintNoTeam
                  : l10n.searchEverythingHint,
              autofocus: true,
              onChanged: (_) => setState(() => _selected = 0),
              onSubmitted: (_) {
                if (hits.isNotEmpty) _choose(hits[selected]);
              },
            ),
          ),
        ),
        SavedNotice(
          saved: farms,
          onRetry: () => ref.read(farmsProvider.notifier).refresh(),
        ),
        Expanded(
          child: hits.isEmpty && farms.isFirstLoad
              ? const _SearchSkeleton()
              : hits.isEmpty && farms.data == null
                  ? ShineEmptyState.error(
                      context: context,
                      message: l10n.farmsNotLoaded,
                      onRetry: () =>
                          ref.read(farmsProvider.notifier).refresh(),
                    )
                  : hits.isEmpty
                      ? ShineEmptyState(
                          icon: Icons.search_off_rounded,
                          title: l10n.nothingMatches(_query.text.trim()),
                          subtitle: l10n.nothingMatchesHint,
                        )
                      : ListView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.sm,
                            0,
                            AppSpacing.sm,
                            AppSpacing.lg,
                          ),
                          children: [
                            for (final (title, items) in groups) ...[
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.lg,
                                  AppSpacing.lg,
                                  AppSpacing.lg,
                                  AppSpacing.xs,
                                ),
                                child: Semantics(
                                  header: true,
                                  child: Text(
                                    title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(color: AppColors.textMuted),
                                  ),
                                ),
                              ),
                              for (final hit in items)
                                _row(hit, index++ == selected),
                            ],
                          ],
                        ),
        ),
        const _KeyLegend(),
      ],
    );
  }

  Widget _row(_Hit hit, bool isSelected) {
    return ValueListenableBuilder<bool>(
      key: isSelected ? _selectedKey : null,
      valueListenable: hasRealKeyboard,
      builder: (context, keyboard, _) => Listener(
        onPointerDown: hit.touch == null ? null : (_) => hit.touch!(),
        child: ListTile(
          minTileHeight: 64,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          shape: AppTheme.shape(AppSpacing.radiusMd),
          selected: keyboard && isSelected,
          selectedTileColor: AppColors.leafSoft,
          selectedColor: AppColors.ink,
          leading: hit.leading,
          title: Text(hit.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: hit.subtitle == null || hit.subtitle!.isEmpty
              ? null
              : Text(
                  hit.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
          onTap: () => _choose(hit),
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(
          color: AppColors.leafSoft,
          shape: AppTheme.shape(12),
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Icon(icon, size: 24, color: AppColors.leaf),
        ),
      );
}

class _SearchSkeleton extends StatelessWidget {
  const _SearchSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShineShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xxxl,
          AppSpacing.lg,
          0,
        ),
        children: [
          for (var i = 0; i < 5; i++)
            const SizedBox(
              height: 64,
              child: Row(
                children: [
                  SkeletonBone(width: 40, height: 40),
                  SizedBox(width: AppSpacing.lg),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBone(width: 160, height: 16),
                      SizedBox(height: AppSpacing.sm),
                      SkeletonBone(width: 112, height: 16),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// What the keys do, for people with a keyboard.
class _KeyLegend extends StatelessWidget {
  const _KeyLegend();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.bodySmall;
    return ValueListenableBuilder<bool>(
      valueListenable: hasRealKeyboard,
      builder: (context, show, _) => !show
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final (key, label) in [
                    ('Enter', l10n.openLabel),
                    ('Esc', l10n.close),
                  ])
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KeyHint([key]),
                        const SizedBox(width: AppSpacing.sm),
                        Text(label, style: style),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}
