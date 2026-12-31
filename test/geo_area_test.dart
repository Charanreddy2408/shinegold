import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shine_gold/shared/utils/geo_area.dart';

void main() {
  test('a real farm boundary spans well under a kilometre', () {
    final span = GeoArea.spanKm(const [
      LatLng(13.2950, 78.5080),
      LatLng(13.2960, 78.5080),
      LatLng(13.2960, 78.5095),
    ]);
    expect(span, greaterThan(0.1));
    expect(span, lessThan(0.5));
  });

  test('pins dropped across districts span far more than a farm', () {
    final span = GeoArea.spanKm(const [
      LatLng(12.97, 78.81),
      LatLng(13.88, 79.40),
      LatLng(13.04, 77.32),
    ]);
    expect(span, greaterThan(200));
  });

  test('has no span without two pins', () {
    expect(GeoArea.spanKm(const []), 0);
    expect(GeoArea.spanKm(const [LatLng(13, 78)]), 0);
  });
}
