import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/procurement_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../procurement/widgets/pickup_row.dart';

/// What is in the calendar: the pickups that are planned and the farms that are
/// ready soon, in one list by day. Nothing at all while there is nothing.
class ComingUp extends ConsumerStatefulWidget {
  const ComingUp({super.key, required this.harvests, required this.onOpenFarm});

  /// Farms with harvest in the next 14 days.
  final List<Farm> harvests;
  final ValueChanged<String> onOpenFarm;

  @override
  ConsumerState<ComingUp> createState() => _ComingUpState();
}

class _ComingUpState extends ConsumerState<ComingUp> {
  static const _shown = 4;

  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pickups = ref.watch(pickupsProvider).data ?? const <Pickup>[];
    final days = <(DateTime, Widget)>[
      for (final pickup in pickups)
        if (pickup.stage == PickupStage.planned)
          (
            pickup.day.toLocal(),
            PickupRow(
              key: ValueKey('pickup-${pickup.id}'),
              pickup: pickup,
              amongOthers: true,
              onTap: () =>
                  unawaited(context.push(AppRoutes.pickup(pickup.id))),
            ),
          ),
      for (final farm in widget.harvests)
        (
          farm.harvestDate.toLocal(),
          _HarvestRow(
            key: ValueKey('harvest-${farm.id}'),
            farm: farm,
            onTouch: () => preloadFarm(ref, farm.id),
            onTap: () => widget.onOpenFarm(farm.id),
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    if (days.isEmpty) return const SizedBox.shrink();
    final shown = _all ? days : days.take(_shown);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.comingUp),
        RowGroup(
          children: [
            for (final (_, row) in shown) row,
            if (shown.length < days.length)
              SizedBox(
                height: AppSpacing.touchTarget,
                child: TextButton(
                  onPressed: () => setState(() => _all = true),
                  child: Text(l10n.showAllCount(days.length)),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Like a [PickupRow]: the day as a leaf off the calendar, and whose crop.
class _HarvestRow extends StatelessWidget {
  const _HarvestRow({
    super.key,
    required this.farm,
    required this.onTouch,
    required this.onTap,
  });

  final Farm farm;
  final VoidCallback onTouch;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Listener(
      onPointerDown: (_) => onTouch(),
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              spacing: AppSpacing.lg,
              children: [
                CalendarLeaf(farm.harvestDate.toLocal()),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        farm.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium,
                      ),
                      Text(
                        [
                          context.l10n.harvestDay,
                          if (farm.crop.trim().isNotEmpty) farm.crop.trim(),
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
