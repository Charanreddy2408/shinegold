import 'dart:math' as math;
import 'dart:ui';

/// Reads the outer ring of a GeoJSON polygon as (latitude, longitude) corners.
/// Accepts a bare geometry or a feature. Returns empty for anything else.
List<(double, double)> boundaryFromGeoJson(Object? json) {
  if (json is! Map) return const [];
  if (json['geometry'] is Map) return boundaryFromGeoJson(json['geometry']);
  if (json['type'] != 'Polygon') return const [];
  final rings = json['coordinates'];
  if (rings is! List || rings.isEmpty || rings.first is! List) return const [];
  final corners = <(double, double)>[
    for (final point in rings.first as List)
      if (point is List &&
          point.length >= 2 &&
          point[0] is num &&
          point[1] is num)
        ((point[1] as num).toDouble(), (point[0] as num).toDouble()),
  ];
  // GeoJSON repeats the first corner at the end.
  if (corners.length > 1 && corners.first == corners.last) corners.removeLast();
  return corners.length >= 3 ? corners : const [];
}

/// Fits a boundary into [size], north up. A degree of longitude is shorter
/// away from the equator, so it is scaled to keep the true shape.
Path landPath(List<(double, double)> boundary, Size size, double inset) {
  final middle = boundary.map((p) => p.$1).reduce((a, b) => a + b) /
      boundary.length *
      math.pi /
      180;
  final points = [
    for (final (lat, lng) in boundary) Offset(lng * math.cos(middle), -lat),
  ];
  var bounds = Rect.fromPoints(points.first, points.first);
  for (final p in points) {
    bounds = bounds.expandToInclude(Rect.fromPoints(p, p));
  }
  final scale = math.min(
    (size.width - inset * 2) / math.max(bounds.width, 1e-9),
    (size.height - inset * 2) / math.max(bounds.height, 1e-9),
  );
  final center = size.center(Offset.zero);
  return Path()
    ..addPolygon(
      [for (final p in points) center + (p - bounds.center) * scale],
      true,
    );
}
