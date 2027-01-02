import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/farm.dart';
import '../providers/farm_distance_provider.dart';
import '../providers/location_provider.dart';
import '../utils/farm_narrow.dart';
import '../utils/l10n_ext.dart';
import 'choice_row.dart';
import 'location_ask.dart';
import 'shine_buttons.dart';
import 'shine_sheet.dart';

typedef FarmFilters = ({FarmNarrow narrow, SortOrder? order});

/// Narrows a farm list by size, distance and crop. The button at the foot
/// counts while the person chooses. Returns null when nothing was applied.
///
/// Its order is only given by lists that can be sorted.
Future<FarmFilters?> showFarmFilters(
  BuildContext context, {
  required FarmFilters now,
  required List<Farm> farms,
  required int Function(FarmNarrow narrow) count,
}) =>
    showShineSheetBody<FarmFilters>(
      context: context,
      builder: (_) => _FarmFilterSheet(now: now, farms: farms, count: count),
    );

class _FarmFilterSheet extends ConsumerStatefulWidget {
  const _FarmFilterSheet({
    required this.now,
    required this.farms,
    required this.count,
  });

  final FarmFilters now;
  final List<Farm> farms;
  final int Function(FarmNarrow narrow) count;

  @override
  ConsumerState<_FarmFilterSheet> createState() => _FarmFilterSheetState();
}

class _FarmFilterSheetState extends ConsumerState<_FarmFilterSheet> {
  late FarmNarrow _narrow = widget.now.narrow;
  late SortOrder? _order = widget.now.order;

  void _set(FarmNarrow narrow) => setState(() => _narrow = narrow);

  void _clear() => setState(() {
        _narrow = const FarmNarrow();
        if (_order != null) _order = SortOrder.nearbyToFarthest;
      });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final from = ref.watch(farmDistancesProvider).from;
    final locating = ref.watch(locationProvider.select((l) => l.loading));
    final knowsPlace = from.hasCoords ||
        widget.farms.any((farm) => farm.distanceKm != null);
    final crops = FarmNarrow.cropsOf(widget.farms);
    final count = widget.count(_narrow);

    Widget one<T>(List<T> values, T chosen, String Function(T) label,
            ValueChanged<T> choose) =>
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final value in values)
              ShineChoice(
                label: label(value),
                selected: value == chosen,
                onTap: () => choose(value),
              ),
          ],
        );

    return ShineSheetBody(
      title: l10n.filters,
      footer: Row(
        spacing: AppSpacing.sm,
        children: [
          TextButton(onPressed: _clear, child: Text(l10n.clearLabel)),
          Expanded(
            child: ShinePrimaryButton(
              label: count == 0 && _narrow.count == 0
                  ? l10n.apply
                  : l10n.showFarmsCount(count),
              // With nothing chosen it is the search that finds no farm, and
              // the filters can still be taken off.
              onPressed: count == 0 && _narrow.count > 0
                  ? null
                  : () => Navigator.pop(
                        context,
                        (narrow: _narrow, order: _order),
                      ),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Part(
            title: l10n.farmSizeAcres,
            child: one<FarmSize?>(
              [null, ...FarmSize.values],
              _narrow.size,
              (size) => switch (size) {
                null => l10n.anySize,
                FarmSize.under5 => l10n.acresUnder(5),
                FarmSize.from5to10 => '5–10',
                FarmSize.from10to25 => '10–25',
                FarmSize.over25 => l10n.acresOver(25),
              },
              (size) => _set(_narrow.withSize(size)),
            ),
          ),
          _Part(
            title: l10n.distanceFromYou,
            child: knowsPlace
                ? one<int?>(
                    [null, ...FarmNarrow.distances],
                    _narrow.withinKm,
                    (km) =>
                        km == null ? l10n.anyDistance : l10n.withinKm('$km'),
                    (km) => _set(_narrow.within(km)),
                  )
                : locating
                    ? Text(l10n.locating)
                    : LocationAsk(
                        padding: EdgeInsets.zero,
                        onLocate:
                            ref.read(locationProvider.notifier).requestLocation,
                      ),
          ),
          if (crops.length > 1)
            _Part(
              title: l10n.cropInput,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final crop in crops)
                    ShineChoice(
                      label: crop.name,
                      many: true,
                      selected: _narrow.crops.contains(crop.key),
                      onTap: () => _set(_narrow.toggle(crop.key)),
                    ),
                ],
              ),
            ),
          if (_order != null)
            _Part(
              title: l10n.sortBy,
              child: one<SortOrder?>(
                SortOrder.values,
                _order,
                (order) => switch (order!) {
                  SortOrder.nearbyToFarthest => l10n.sortNearby,
                  SortOrder.farthestToNearby => l10n.sortFarthest,
                  SortOrder.nameAsc => l10n.sortName,
                },
                (order) => setState(() => _order = order),
              ),
            ),
        ],
      ),
    );
  }
}

class _Part extends StatelessWidget {
  const _Part({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            child,
          ],
        ),
      );
}
