import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/executive.dart';
import '../../../data/models/farm.dart';
import '../../../data/models/visit_form.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/list_search.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../../shared/widgets/ux_components.dart';

/// Asks who looks after [farm]. Returns the new team, or null when nothing
/// was changed.
Future<List<AssignedExecutive>?> showAdminFarmAssignSheet(
  BuildContext context,
  Farm farm,
) =>
    showShineSheetBody<List<AssignedExecutive>>(
      context: context,
      builder: (_) => _AssignSheet(farm: farm),
    );

class _AssignSheet extends ConsumerStatefulWidget {
  const _AssignSheet({required this.farm});

  final Farm farm;

  @override
  ConsumerState<_AssignSheet> createState() => _AssignSheetState();
}

class _AssignSheetState extends ConsumerState<_AssignSheet> {
  /// A short team is quicker to read than to search.
  static const _searchFrom = 8;

  final _search = TextEditingController();
  late final _before = {for (final e in widget.farm.team) e.id};
  late final _chosen = {..._before};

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

  void _save(List<Executive> team) {
    final changed =
        _chosen.length != _before.length || !_chosen.containsAll(_before);
    Navigator.pop(
      context,
      changed
          ? [
              for (final e in team)
                if (_chosen.contains(e.id))
                  AssignedExecutive(id: e.id, name: e.name),
              // Someone who is not in this list was not taken off either.
              for (final e in widget.farm.team)
                if (!team.any((t) => t.id == e.id)) e,
            ]
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(teamProvider);
    // Blocked people cannot visit, so they are only listed to be taken off.
    final team = [
      for (final e in saved.data ?? const <Executive>[])
        if (e.status != ExecutiveStatus.blocked || _before.contains(e.id)) e,
    ]..sort((a, b) {
        final (inA, inB) = (_before.contains(a.id), _before.contains(b.id));
        if (inA != inB) return inA ? -1 : 1;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    final shown = [
      for (final e in team)
        if (matchesListSearch(_search.text, [e.name, e.employeeId, e.mobile]))
          e,
    ];

    return ShineSheetBody(
      title: l10n.assignExecutives,
      subtitle: widget.farm.name,
      footer: ShinePrimaryButton(
        label: l10n.saveAssignment,
        onPressed: team.isEmpty ? null : () => _save(team),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (saved.isFirstLoad)
            const _Skeleton()
          else if (saved.data == null)
            FriendlyErrorBanner(
              message: formatApiError(saved.error!),
              onRetry: () => ref.read(teamProvider.notifier).refresh(),
            )
          else if (team.isEmpty)
            Text(l10n.addFirstExecutive),
          if (team.length >= _searchFrom)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ShineSearchBar(
                controller: _search,
                hint: l10n.searchByNameIdMobile,
                onChanged: (_) => setState(() {}),
              ),
            ),
          if (team.isNotEmpty && shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(l10n.tryDifferentSearch),
            ),
          for (final e in shown)
            CheckboxListTile(
              key: ValueKey(e.id),
              contentPadding: EdgeInsets.zero,
              title: Text(e.name),
              subtitle: Text(
                e.status == ExecutiveStatus.blocked
                    ? '${e.employeeId} · ${l10n.blockedLabel}'
                    : '${e.employeeId} · '
                        '${l10n.assignedFarmsCount(e.farmsAssigned)}',
              ),
              value: _chosen.contains(e.id),
              onChanged: (on) => setState(
                () => on == true ? _chosen.add(e.id) : _chosen.remove(e.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => ShineShimmer(
        child: Column(
          children: [
            for (var i = 0; i < 4; i++)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: SkeletonBone(height: 48, radius: AppSpacing.radiusSm),
              ),
          ],
        ),
      );
}
