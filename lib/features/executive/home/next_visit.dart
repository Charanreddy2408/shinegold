import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../shared/motion/card_deck.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/distance_format.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/open_maps.dart';
import '../../../shared/widgets/farm_mark.dart';
import '../../../shared/widgets/quick_action.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';

/// The farms to visit on a pile, the next one on top, and everything to do
/// about it in one row under the thumb: start, ring the farmer, find the way.
/// Push the top card aside to go somewhere else first; the row is always for
/// the farm on top.
class NextVisit extends StatefulWidget {
  const NextVisit({
    super.key,
    required this.farms,
    required this.onStart,
    required this.onOpen,
  });

  /// At least one, the next one first.
  final List<Farm> farms;

  /// Starts or continues the visit to this farm.
  final ValueChanged<Farm> onStart;
  final ValueChanged<Farm> onOpen;

  @override
  State<NextVisit> createState() => _NextVisitState();
}

class _NextVisitState extends State<NextVisit> {
  String? _top;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final farms = widget.farms;
    final next = farms.where((f) => f.id == _top).firstOrNull ?? farms.first;
    final mobile = next.farmer.mobile.trim();
    final hasPlace = next.latitude != 0 || next.longitude != 0;
    void directions() =>
        unawaited(openDirections(context, next.latitude, next.longitude));
    final start = ShinePrimaryButton(
      icon: Icons.play_arrow_rounded,
      label: next.status == FarmVisitStatus.ongoing
          ? l10n.continueVisit
          : l10n.startVisit,
      onPressed: () => widget.onStart(next),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          CardDeck<Farm>(
            items: farms,
            idOf: (farm) => farm.id,
            onTop: (farm) => setState(() => _top = farm.id),
            builder: (_, farm) => _FarmCard(
              farm,
              flies: farm.id == next.id,
              onTap: () => widget.onOpen(farm),
            ),
          ),
          if (isCramped(context)) ...[
            start,
            if (mobile.isNotEmpty || hasPlace)
              FarmerContactActions(
                mobile: mobile,
                farmerName: next.farmer.displayName,
                extra: [
                  if (hasPlace)
                    QuickAction(
                      icon: Icons.directions_rounded,
                      label: l10n.directions,
                      onTap: directions,
                    ),
                ],
              ),
          ] else
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(child: start),
                if (mobile.isNotEmpty)
                  SquareAction(
                    icon: Icons.call_rounded,
                    label: l10n.callPerson(next.farmer.displayName),
                    onTap: () => unawaited(
                      ContactLauncher.callOrSnack(context, mobile),
                    ),
                  ),
                if (hasPlace)
                  SquareAction(
                    icon: Icons.directions_rounded,
                    label: l10n.directions,
                    onTap: directions,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _FarmCard extends StatelessWidget {
  const _FarmCard(this.farm, {required this.flies, required this.onTap});

  final Farm farm;

  /// Its mark flies to the farm page: the one on top.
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
          FarmMark(
            farmId: farm.id,
            name: farm.name,
            boundary: farm.boundary,
            photoUrl: farm.photoUrls.firstOrNull,
            size: 48,
            hero: flies,
          ),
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
          if (!cramped && away != null) Text(away, style: text.titleSmall),
        ],
      ),
    );
  }
}
