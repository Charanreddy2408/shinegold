import 'package:flutter/material.dart';

import '../../../data/models/enums.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/ring_card.dart';
import 'today.dart';

/// Today at a glance: the ring, what is left, and the one button that matters.
class DayCard extends StatelessWidget {
  const DayCard({
    super.key,
    required this.today,
    required this.hasFarms,
    required this.onStart,
    required this.onAddFarm,
  });

  final Today today;
  final bool hasFarms;

  /// Starts or continues the visit to the first farm in [Today.toVisit].
  final VoidCallback onStart;
  final VoidCallback onAddFarm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final next = today.toVisit.firstOrNull;
    return RingCard(
      title: !hasFarms
          ? l10n.noFarmsAssignedYet
          : next == null
              ? l10n.allFarmsVisited
              : l10n.farmsToVisitCount(today.toVisit.length),
      lines: [
        if (!hasFarms) l10n.noFarmsAssignedHint,
        if (hasFarms && today.done > 0) l10n.visitedTodayCount(today.done),
        if (next != null) l10n.nextFarmIs(next.name),
      ],
      done: today.done,
      total: today.total,
      ringLabel: l10n.dayRingLabel(today.done, today.total),
      button: !hasFarms
          ? (Icons.add_location_alt_rounded, l10n.onboardFarm, onAddFarm)
          : next == null
              ? null
              : (
                  Icons.play_arrow_rounded,
                  next.status == FarmVisitStatus.ongoing
                      ? l10n.continueVisit
                      : l10n.startVisit,
                  onStart,
                ),
    );
  }
}
