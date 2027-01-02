import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/farm_narrow.dart';
import '../utils/location_coords.dart';
import 'auth_provider.dart';
import 'location_provider.dart';

/// How far the farms are from where the person is, or else from their home.
final farmDistancesProvider = Provider<FarmDistances>(
  (ref) => FarmDistances(
    resolveLocationCoords(
      devicePosition: ref.watch(locationProvider.select((l) => l.position)),
      user: ref.watch(currentUserProvider),
    ),
  ),
);
