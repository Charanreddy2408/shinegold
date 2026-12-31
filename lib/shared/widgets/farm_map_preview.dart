import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import '../utils/open_maps.dart';

/// Where the farm is, with its land drawn in. A still picture, so scrolling the
/// page never gets stuck in it. Tapping it opens directions.
class FarmMapPreview extends StatelessWidget {
  const FarmMapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    this.boundary = const [],
    this.height = 180,
  });

  final double latitude;
  final double longitude;

  /// Land corners as (latitude, longitude).
  final List<(double, double)> boundary;
  final double height;

  @override
  Widget build(BuildContext context) {
    final corners = [for (final (lat, lng) in boundary) LatLng(lat, lng)];
    final hasLand = corners.length >= 3;
    final center = LatLng(latitude, longitude);
    return Semantics(
      button: true,
      label: context.l10n.openInGoogleMaps,
      excludeSemantics: true,
      onTap: () => openDirections(context, latitude, longitude),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              FlutterMap(
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: 15,
                  initialCameraFit: hasLand
                      ? CameraFit.coordinates(
                          coordinates: corners,
                          padding: const EdgeInsets.all(AppSpacing.xxxl),
                          maxZoom: 17,
                        )
                      : null,
                  // Shows through where the map itself has not loaded.
                  backgroundColor: AppColors.leafSoft,
                  interactionOptions:
                      const InteractionOptions(flags: InteractiveFlag.none),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
                    subdomains: const ['a', 'b', 'c', 'd'],
                    userAgentPackageName: 'com.shinegold.shine_gold',
                  ),
                  if (hasLand)
                    PolygonLayer(
                      polygons: [
                        Polygon(
                          points: corners,
                          color: AppColors.leaf.withValues(alpha: 0.22),
                          borderColor: AppColors.leaf,
                          borderStrokeWidth: 2.5,
                        ),
                      ],
                    )
                  else
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: center,
                          width: 40,
                          height: 40,
                          alignment: Alignment.topCenter,
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: AppColors.leaf,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: _Credit(),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => openDirections(context, latitude, longitude),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The map data is free to use as long as its makers are named.
class _Credit extends StatelessWidget {
  const _Credit();

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.white.withValues(alpha: 0.8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(
            '© OpenStreetMap, © CARTO',
            textScaler: TextScaler.noScaling,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
}
