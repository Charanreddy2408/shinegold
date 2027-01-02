import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../utils/cramped.dart';
import 'balanced_text.dart';
import 'farm_row.dart';
import 'link_row.dart';
import 'press_scale.dart';
import 'shine_card.dart';
import 'stat_tile.dart';

typedef Place = ({IconData icon, String title, VoidCallback onTap});

/// A few places to go to, side by side in one card. Under each other as rows
/// where the words need the room.
class PlaceStrip extends StatelessWidget {
  const PlaceStrip({super.key, required this.places});

  final List<Place> places;

  @override
  Widget build(BuildContext context) {
    if (isCramped(context)) {
      return RowGroup(
        children: [
          for (final place in places)
            LinkRow(icon: place.icon, title: place.title, onTap: place.onTap),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ShineCard(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final place in places) Expanded(child: _One(place))],
          ),
        ),
      ),
    );
  }
}

class _One extends StatelessWidget {
  const _One(this.place);

  final Place place;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          button: true,
          child: PressScale(
            builder: (_, states) => Material(
              type: MaterialType.transparency,
              child: InkWell(
                statesController: states,
                customBorder: AppTheme.shape(
                  AppSpacing.inner(AppSpacing.radiusLg, AppSpacing.sm),
                ),
                onTap: place.onTap,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    spacing: AppSpacing.sm,
                    children: [
                      TintIcon(icon: place.icon, size: 48),
                      BalancedText(
                        place.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
