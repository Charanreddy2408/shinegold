import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../shared/motion/card_deck.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/distance_format.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/farm_mark.dart';
import '../../../shared/widgets/ring_card.dart';
import '../../../shared/widgets/shine_card.dart';
import 'today.dart';

/// Today at a glance: the ring, what is left, and the one button that matters.
/// The farms to visit lie on a pile, the nearest on top. Push it aside to go
/// somewhere else first; the button is always for the farm on top.
class DayCard extends StatefulWidget {
  const DayCard({
    super.key,
    required this.today,
    required this.hasFarms,
    required this.onStart,
    required this.onOpen,
    required this.onAddFarm,
  });

  final Today today;
  final bool hasFarms;

  /// Starts or continues the visit to this farm.
  final ValueChanged<Farm> onStart;
  final ValueChanged<Farm> onOpen;
  final VoidCallback onAddFarm;

  @override
  State<DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<DayCard> {
  String? _top;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = widget.today;
    final farms = today.toVisit;
    final next =
        farms.where((farm) => farm.id == _top).firstOrNull ?? farms.firstOrNull;
    return RingCard(
      title: !widget.hasFarms
          ? l10n.noFarmsAssignedYet
          : next == null
              ? l10n.allFarmsVisited
              : l10n.farmsToVisitCount(farms.length),
      lines: [
        if (!widget.hasFarms) l10n.noFarmsAssignedHint,
        if (widget.hasFarms && today.done > 0)
          l10n.visitedTodayCount(today.done),
      ],
      done: today.done,
      total: today.total,
      ringLabel: l10n.dayRingLabel(today.done, today.total),
      below: next == null
          ? null
          : CardDeck<Farm>(
              items: farms,
              idOf: (farm) => farm.id,
              onTop: (farm) => setState(() => _top = farm.id),
              builder: (_, farm) => _FarmCard(
                farm,
                flies: farms.length == 1,
                onTap: () => widget.onOpen(farm),
              ),
            ),
      button: !widget.hasFarms
          ? (
              Icons.add_location_alt_rounded,
              l10n.onboardFarm,
              widget.onAddFarm,
            )
          : next == null
              ? null
              : (
                  Icons.play_arrow_rounded,
                  next.status == FarmVisitStatus.ongoing
                      ? l10n.continueVisit
                      : l10n.startVisit,
                  () => widget.onStart(next),
                ),
    );
  }
}

class _FarmCard extends StatelessWidget {
  const _FarmCard(this.farm, {required this.flies, required this.onTap});

  final Farm farm;

  /// Its mark flies to the farm page. With more farms the list below does that.
  final bool flies;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final cramped = isCramped(context);
    final away = switch (farm.distanceKm) {
      final km? => l10n.kmShort(formatKm(km)),
      null => null,
    };
    final visited = farm.lastVisited == null
        ? l10n.notVisitedYet
        : l10n.lastVisitDate(shortDay(context, farm.lastVisited!));
    return ShineCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        spacing: AppSpacing.lg,
        children: [
          FarmMark(farmId: farm.id, name: farm.name, size: 48, hero: flies),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  farm.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
                Text(
                  [if (cramped && away != null) away, visited].join(' · '),
                  maxLines: cramped ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
          if (!cramped && away != null) Text(away, style: text.labelLarge),
        ],
      ),
    );
  }
}
