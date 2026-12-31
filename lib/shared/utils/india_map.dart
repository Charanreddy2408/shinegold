import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/farm.dart';

/// One state on the map.
class IndiaState {
  const IndiaState(this.name, this.path);

  final String name;

  /// In [IndiaMap.size] units.
  final Path path;
}

/// Read once, then there at once for every page that shows it.
final indiaMapProvider = FutureProvider<IndiaMap>((ref) => IndiaMap._load());

/// The outline of every state, drawn flat on one sheet.
class IndiaMap {
  const IndiaMap(this.states);

  static const _west = 67.8;
  static const _east = 97.7;
  static const _south = 6.4;
  static const _north = 37.4;
  static const _perDegree = 40.0;

  /// A degree of longitude is shorter this far from the equator.
  static final _squeeze = math.cos((_north + _south) / 2 * math.pi / 180);

  static final size = Size(
    (_east - _west) * _perDegree * _squeeze,
    (_north - _south) * _perDegree,
  );

  static Future<IndiaMap> _load() async {
    final json =
        jsonDecode(await rootBundle.loadString('assets/maps/india_states.json'))
            as List<dynamic>;
    return IndiaMap([
      for (final state in json.cast<Map<String, dynamic>>())
        IndiaState(
          state['name'] as String,
          Path()
            ..addPolygon(
              [
                for (final point in state['ring'] as List<dynamic>)
                  place(
                    ((point as List<dynamic>)[1] as num).toDouble(),
                    (point[0] as num).toDouble(),
                  ),
              ],
              true,
            ),
        ),
    ]);
  }

  static Offset place(double latitude, double longitude) => Offset(
        (longitude - _west) * _perDegree * _squeeze,
        (_north - latitude) * _perDegree,
      );

  final List<IndiaState> states;

  IndiaState? named(String name) =>
      states.where((s) => s.name == name).firstOrNull;

  String? stateAt(Offset place) =>
      states.where((s) => s.path.contains(place)).firstOrNull?.name;

  /// The farm's state: the one its address names, else the one its position
  /// falls in. Null when neither says.
  String? stateOf(Farm farm) {
    for (final part in farm.location.split(',').reversed) {
      final name = part.trim().toLowerCase();
      if (name.isEmpty) continue;
      for (final state in states) {
        if (state.name.toLowerCase() == name) return state.name;
      }
    }
    if (farm.latitude == 0 && farm.longitude == 0) return null;
    return stateAt(place(farm.latitude, farm.longitude));
  }

  /// Farms by state, most farms first and unplaced ones (null) last.
  List<(String?, List<Farm>)> group(List<Farm> farms) {
    final groups = <String?, List<Farm>>{};
    for (final farm in farms) {
      (groups[stateOf(farm)] ??= []).add(farm);
    }
    return [for (final e in groups.entries) (e.key, e.value)]..sort((a, b) {
        if ((a.$1 == null) != (b.$1 == null)) return a.$1 == null ? 1 : -1;
        final byCount = b.$2.length - a.$2.length;
        return byCount != 0 ? byCount : (a.$1 ?? '').compareTo(b.$1 ?? '');
      });
  }
}
