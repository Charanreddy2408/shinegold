import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import '../utils/open_maps.dart';
import 'map_base.dart';

/// Where the farm is, with its land drawn in. A still picture, so scrolling the
/// page never gets stuck in it. Tapping it opens directions, unless [onTap] says
/// otherwise.
class FarmMapPreview extends StatelessWidget {
  const FarmMapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    this.boundary = const [],
    this.height = 180,
    this.label,
    this.onTap,
  });

  final double latitude;
  final double longitude;

  /// Land corners as (latitude, longitude).
  final List<(double, double)> boundary;
  final double height;

  /// What a tap does, for screen readers.
  final String? label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final corners = [for (final (lat, lng) in boundary) LatLng(lat, lng)];
    final hasLand = corners.length >= 3;
    final center = LatLng(latitude, longitude);
    final open =
        onTap ?? () => openDirections(context, latitude, longitude);
    return Semantics(
      button: true,
      label: label ?? context.l10n.openInGoogleMaps,
      excludeSemantics: true,
      onTap: open,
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
                  const MapTiles(),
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
                child: MapCredit(),
              ),
              Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: open,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
