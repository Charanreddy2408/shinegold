import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/farm.dart';
import '../providers/farm_data.dart';
import '../utils/date_text.dart';
import '../utils/l10n_ext.dart';
import '../utils/list_search.dart';
import 'farm_row.dart';
import 'shine_empty_state.dart';
import 'sun_loader.dart';
import 'ux_components.dart';

/// Which farm something is for: the chosen one, or the ones to choose from
/// with the nearest harvest on top.
class FarmPicker extends ConsumerStatefulWidget {
  const FarmPicker({
    super.key,
    required this.farmId,
    required this.onChosen,
    this.fixed = false,
    this.missing = false,
  });

  final String? farmId;

  /// Null when the choice is taken back.
  final ValueChanged<String?> onChosen;

  /// Came with the page, such as from the farm's own page.
  final bool fixed;

  /// Asked for, and still not chosen.
  final bool missing;

  @override
  ConsumerState<FarmPicker> createState() => _FarmPickerState();
}

class _FarmPickerState extends ConsumerState<FarmPicker> {
  final _search = TextEditingController();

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(farmsProvider);
    final farms = saved.data ?? const <Farm>[];
    final chosen = farms.where((f) => f.id == widget.farmId).firstOrNull;
    if (chosen != null) {
      return RowGroup(
        children: [
          Row(
            children: [
              Expanded(
                child: FarmRow(
                  id: chosen.id,
                  name: chosen.name,
                  farm: chosen,
                  line: '${chosen.crop} · ${chosen.farmer.displayName}',
                  hero: false,
                  onTap: widget.fixed ? null : () => widget.onChosen(null),
                ),
              ),
              if (!widget.fixed)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
                  child: TextButton(
                    onPressed: () => widget.onChosen(null),
                    child: Text(l10n.change),
                  ),
                ),
            ],
          ),
        ],
      );
    }
    if (saved.data == null) {
      final error = saved.error;
      return _sides(
        error == null
            ? const Center(child: SunLoader())
            : FriendlyErrorBanner(
                message: formatApiError(error),
                onRetry: () =>
                    unawaited(ref.read(farmsProvider.notifier).refresh()),
              ),
      );
    }
    final found = [
      for (final farm in farms)
        if (matchesListSearch(
          _search.text,
          [
            farm.name,
            farm.farmer.name,
            farm.farmer.mobile,
            farm.location,
            farm.crop,
          ],
        ))
          farm,
    ]..sort((a, b) => a.harvestDate.compareTo(b.harvestDate));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        _sides(
          ShineSearchBar(
            controller: _search,
            hint: l10n.searchFarmFarmerMobile,
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (found.isEmpty)
          _sides(Text(l10n.noPickupsHere))
        else
          RowGroup(
            children: [
              for (final farm in found.take(5))
                FarmRow(
                  id: farm.id,
                  name: farm.name,
                  farm: farm,
                  line: '${farm.crop} · ${farm.farmer.displayName}',
                  trailing: farm.hasHarvestDate
                      ? shortDay(context, farm.harvestDate)
                      : '',
                  hero: false,
                  onTap: () => widget.onChosen(farm.id),
                ),
            ],
          ),
        if (widget.missing)
          _sides(
            Text(
              l10n.whichFarm,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: AppColors.error),
            ),
          ),
      ],
    );
  }

  static Widget _sides(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: child,
      );
}
