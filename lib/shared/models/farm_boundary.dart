import 'package:latlong2/latlong.dart';

/// What the map screen starts with.
class BoundaryPickerArgs {
  const BoundaryPickerArgs({this.corners = const [], this.position});

  final List<LatLng> corners;

  /// Where the person is, when already known.
  final LatLng? position;
}
