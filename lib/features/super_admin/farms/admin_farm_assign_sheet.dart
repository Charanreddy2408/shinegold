import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/executive.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../../shared/widgets/ux_components.dart';

Future<bool?> showAdminFarmAssignSheet(
  BuildContext context,
  WidgetRef ref,
  Farm farm,
) {
  return showShineSheetBody<bool>(
    context: context,
    builder: (_) => _AdminFarmAssignSheet(farm: farm),
  );
}

class _AdminFarmAssignSheet extends ConsumerStatefulWidget {
  const _AdminFarmAssignSheet({required this.farm});

  final Farm farm;

  @override
  ConsumerState<_AdminFarmAssignSheet> createState() =>
      _AdminFarmAssignSheetState();
}

class _AdminFarmAssignSheetState extends ConsumerState<_AdminFarmAssignSheet> {
  List<Executive> _executives = [];
  final Set<String> _selected = {};
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.farm.assignedExecutives.map((e) => e.id));
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(executiveRepositoryProvider).list();
      if (mounted) {
        setState(() {
          _executives = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = formatApiError(e);
        });
      }
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(farmRepositoryProvider).assignFarmExecutives(
            widget.farm.id,
            executiveIds: _selected.toList(),
            mode: 'replace',
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = formatApiError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShineSheetBody(
      title: context.l10n.assignExecutives,
      subtitle: widget.farm.name,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null) ...[
            FriendlyErrorBanner(
              message: _error!,
              onRetry: _executives.isEmpty ? _load : null,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ShinePrimaryButton(
            label: context.l10n.saveAssignment,
            isLoading: _saving,
            onPressed: _loading || _executives.isEmpty ? null : _save,
          ),
        ],
      ),
      child: _loading
          ? const SizedBox(
              height: 168,
              child: ListLoadingSkeleton(itemCount: 2, itemHeight: 56),
            )
          : Column(
              children: [
                for (final exec in _executives)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(exec.name),
                    subtitle: Text(exec.employeeId),
                    value: _selected.contains(exec.id),
                    onChanged: (on) => setState(
                      () => on == true
                          ? _selected.add(exec.id)
                          : _selected.remove(exec.id),
                    ),
                  ),
              ],
            ),
    );
  }
}
