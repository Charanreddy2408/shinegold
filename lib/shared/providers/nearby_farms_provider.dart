import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/models/farm.dart';
import '../utils/location_coords.dart';
import 'auth_provider.dart';
import 'farm_data.dart';
import 'location_provider.dart';

/// Farms around where the person is now, nearest first.
@immutable
class NearbyFarms {
  const NearbyFarms({
    this.farms = const [],
    this.closest,
    this.hasPlace = false,
    this.fromHome = false,
  });

  /// Farms near Hyderabad are often 8 to 20 km from a city pin.
  static const radiusKm = 25;

  /// How often the position is read again while travelling.
  static const refreshEvery = Duration(minutes: 3);

  factory NearbyFarms.from(List<Farm> farms, LocationCoords from) {
    if (!from.hasCoords) return const NearbyFarms();
    final placed = [
      for (final farm in farms)
        if (farm.latitude != 0 || farm.longitude != 0)
          farm.copyWith(
            distanceKm: Geolocator.distanceBetween(
                  from.latitude!,
                  from.longitude!,
                  farm.latitude,
                  farm.longitude,
                ) /
                1000,
          ),
    ]..sort((a, b) => a.distanceKm!.compareTo(b.distanceKm!));
    return NearbyFarms(
      farms: placed.where((f) => f.distanceKm! <= radiusKm).toList(),
      closest: placed.firstOrNull,
      hasPlace: true,
    );
  }

  final List<Farm> farms;

  /// The nearest farm, even when it is outside [radiusKm].
  final Farm? closest;

  double? get closestKm => closest?.distanceKm;

  /// False when there is neither a position nor a home to measure from.
  final bool hasPlace;

  /// Measured from the home location because the phone gave no position.
  final bool fromHome;
}

/// Worked out on the phone from the saved farms, so it moves with the person
/// and needs no signal.
final nearbyFarmsProvider = Provider<NearbyFarms>((ref) {
  final position = ref.watch(locationProvider.select((l) => l.position));
  final near = NearbyFarms.from(
    ref.watch(farmsProvider.select((s) => s.data)) ?? const [],
    resolveLocationCoords(
      devicePosition: position,
      user: ref.watch(currentUserProvider),
    ),
  );
  return NearbyFarms(
    farms: near.farms,
    closest: near.closest,
    hasPlace: near.hasPlace,
    fromHome: near.hasPlace && position == null,
  );
});
