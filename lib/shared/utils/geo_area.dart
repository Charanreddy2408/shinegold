import 'package:latlong2/latlong.dart';

/// Corners further apart than this were dropped on a zoomed-out map.
const maxFarmKm = 5;

/// Geometry helpers for farm boundary pins.
///
/// Area is deliberately not computed here: acreage is entered by hand on the
/// onboarding form, the pins only describe where the farm is.
class GeoArea {
  GeoArea._();

  static LatLng centroid(List<LatLng> points) {
    if (points.isEmpty) return const LatLng(0, 0);
    if (points.length == 1) return points.first;

    var lat = 0.0;
    var lng = 0.0;
    for (final p in points) {
      lat += p.latitude;
      lng += p.longitude;
    }
    return LatLng(lat / points.length, lng / points.length);
  }

  /// Distance in km between the two pins that are furthest apart.
  static double spanKm(List<LatLng> points) {
    const distance = Distance();
    var widest = 0.0;
    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        final meters = distance.as(LengthUnit.Meter, points[i], points[j]);
        if (meters > widest) widest = meters;
      }
    }
    return widest / 1000;
  }

  static Map<String, dynamic> toGeoJsonPolygon(List<LatLng> points) {
    final ring = [
      for (final p in points) [p.longitude, p.latitude],
      [points.first.longitude, points.first.latitude],
    ];
    return {
      'type': 'Polygon',
      'coordinates': [ring],
    };
  }
}
