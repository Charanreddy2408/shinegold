import 'package:flutter/material.dart';

import '../../../shared/widgets/corners.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/farm_mark.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/status_chip.dart';

/// The farmer's own land, drawn from its real corners, and when it is ready.
class FarmLandCard extends StatelessWidget {
  const FarmLandCard({
    super.key,
    required this.farm,
    this.large = false,
    this.onTap,
  });

  final FarmerFarm farm;

  /// The land across the whole card, when its shape is known.
  final bool large;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final harvest = farm.harvestDate;
    final drawn = large && farm.boundary.length >= 3;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ShineCard(
        onTap: onTap,
        child: Flex(
          direction: drawn ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment:
              drawn ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
          mainAxisSize: drawn ? MainAxisSize.min : MainAxisSize.max,
          spacing: AppSpacing.lg,
          children: [
            if (drawn)
              Semantics(
                image: true,
                label: farm.name,
                child: SizedBox(
                  height: 128,
                  // Inside the card, so it knows its corner.
                  child: Builder(
                    builder: (context) => DecoratedBox(
                      decoration: ShapeDecoration(
                        gradient: AppColors.leafGradient,
                        shape: AppTheme.shape(
                          Corners.of(context, AppSpacing.radiusMd),
                        ),
                      ),
                      child: CustomPaint(
                        painter: LandShapePainter(farm.boundary),
                      ),
                    ),
                  ),
                ),
              )
            else
              FarmMark(
                farmId: farm.id,
                name: farm.name,
                boundary: farm.boundary,
                photoUrl: farm.photoUrl,
                size: 96,
                hero: false,
              ),
            Flexible(
              fit: drawn ? FlexFit.loose : FlexFit.tight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(farm.name, style: text.titleMedium),
                  Text(
                    [
                      if (farm.crop.isNotEmpty) farm.crop,
                      if (farm.acres > 0)
                        l10n.acresLabel(formatAcres(farm.acres)),
                    ].join(' · '),
                    style: text.bodyLarge,
                  ),
                  if (farm.place != null)
                    Text(farm.place!, style: text.bodyMedium),
                  const SizedBox(height: AppSpacing.sm),
                  if (harvest == null)
                    Text(l10n.harvestDateNotSet, style: text.bodyMedium)
                  else ...[
                    Text(
                      l10n.harvestDateOnly(shortDay(context, harvest)),
                      style: text.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ShineTag(
                      label: harvestCountdown(context, harvest),
                      tone: ShineTone.waiting,
                      icon: Icons.event_rounded,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
