import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/models/farm.dart';
import 'location_coords.dart';

/// How big a farm is, in acres.
enum FarmSize {
  under5,
  from5to10,
  from10to25,
  over25;

  bool holds(double acres) => switch (this) {
        under5 => acres < 5,
        from5to10 => acres >= 5 && acres < 10,
        from10to25 => acres >= 10 && acres <= 25,
        over25 => acres > 25,
      };
}

/// What the filter button narrows a farm list to. A farm that does not say how
/// big it is, or where, is only left out when that is what was asked.
@immutable
class FarmNarrow {
  const FarmNarrow({this.size, this.withinKm, this.crops = const {}});

  /// The steps to choose from.
  static const distances = [5, 10, 25, 50];

  final FarmSize? size;
  final int? withinKm;

  /// As [cropKey] writes them. Empty for every crop.
  final Set<String> crops;

  /// How many of the three are on.
  int get count =>
      (size == null ? 0 : 1) +
      (withinKm == null ? 0 : 1) +
      (crops.isEmpty ? 0 : 1);

  bool matches(Farm farm, FarmDistances from) {
    final acres = farm.totalAcres;
    if (size != null && (acres <= 0 || !size!.holds(acres))) return false;
    if (withinKm != null) {
      final km = from.km(farm);
      if (km == null || km > withinKm!) return false;
    }
    return crops.isEmpty || crops.contains(cropKey(farm.crop));
  }

  FarmNarrow withSize(FarmSize? size) =>
      FarmNarrow(size: size, withinKm: withinKm, crops: crops);

  FarmNarrow within(int? km) =>
      FarmNarrow(size: size, withinKm: km, crops: crops);

  FarmNarrow toggle(String crop) => FarmNarrow(
        size: size,
        withinKm: withinKm,
        crops: crops.contains(crop)
            ? ({...crops}..remove(crop))
            : {...crops, crop},
      );

  /// "Mango" and "mango " are one crop.
  static String cropKey(String crop) => crop.trim().toLowerCase();

  /// The crops there are, the most grown first, each as it is mostly written.
  static List<({String key, String name})> cropsOf(Iterable<Farm> farms) {
    final names = <String, String>{};
    final counts = <String, int>{};
    for (final farm in farms) {
      final key = cropKey(farm.crop);
      if (key.isEmpty) continue;
      names.putIfAbsent(key, () => farm.crop.trim());
      counts[key] = (counts[key] ?? 0) + 1;
    }
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final more = counts[b]!.compareTo(counts[a]!);
        return more != 0 ? more : a.compareTo(b);
      });
    return [for (final key in keys) (key: key, name: names[key]!)];
  }
}

/// How far each farm is, worked out on the phone so it needs no signal. Falls
/// back to what the server said.
class FarmDistances {
  const FarmDistances([this.from = const LocationCoords()]);

  final LocationCoords from;

  double? km(Farm farm) {
    final hasPlace = farm.latitude != 0 || farm.longitude != 0;
    if (!from.hasCoords || !hasPlace) return farm.distanceKm;
    return Geolocator.distanceBetween(
          from.latitude!,
          from.longitude!,
          farm.latitude,
          farm.longitude,
        ) /
        1000;
  }
}
