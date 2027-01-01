import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The one background map used across the app. OpenStreetMap asks for no key,
/// only that the app names itself and its makers are named on the map.
class MapTiles extends StatelessWidget {
  const MapTiles({super.key});

  @override
  Widget build(BuildContext context) => TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        // Closer than this the last picture is enlarged.
        maxNativeZoom: 19,
        userAgentPackageName: 'com.shinegold.shine_gold',
      );
}

/// The map data is free to use as long as its makers are named.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.white.withValues(alpha: 0.8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(
            '© OpenStreetMap contributors',
            textScaler: TextScaler.noScaling,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
}
