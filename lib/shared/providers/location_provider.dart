import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// Why the phone would not say where it is.
enum LocationProblem {
  /// Location is switched off for the whole phone.
  off,

  /// The person said no, and can be asked again.
  notAllowed,

  /// Only the phone's settings can allow it now.
  blocked,

  /// Allowed and on, but no position was found.
  notFound,
}

class LocationState {
  const LocationState({
    this.position,
    this.permissionGranted = false,
    this.loading = false,
    this.problem,
  });

  final Position? position;
  final bool permissionGranted;
  final bool loading;

  /// What went wrong the last time. There may still be an older [position].
  final LocationProblem? problem;

  bool get hasFix => position != null;

  /// Nothing to measure from.
  bool get failed => problem != null && !hasFix;

  LocationState copyWith({
    Position? position,
    bool? permissionGranted,
    bool? loading,
    LocationProblem? problem,
  }) =>
      LocationState(
        position: position ?? this.position,
        permissionGranted: permissionGranted ?? this.permissionGranted,
        loading: loading ?? this.loading,
        problem: problem,
      );
}

class LocationNotifier extends StateNotifier<LocationState> {
  LocationNotifier() : super(const LocationState());

  Timer? _trackingTimer;
  Future<void>? _inFlightRequest;

  /// Whether the phone would say it without asking the person first.
  Future<bool> isAllowed() async {
    try {
      final permission = await Geolocator.checkPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestLocation() async {
    // Coalesce concurrent callers (admin shell + nearby refresh) so one prompt
    // / fix is shared instead of the second call exiting while loading.
    final existing = _inFlightRequest;
    if (existing != null) {
      await existing;
      return;
    }

    final future = _requestLocationInternal();
    _inFlightRequest = future;
    try {
      await future;
    } finally {
      if (identical(_inFlightRequest, future)) {
        _inFlightRequest = null;
      }
    }
  }

  /// Browsers have no last-known position and the plugin throws there, which
  /// used to abort the whole request before asking for a live fix.
  Future<Position?> _lastKnownPosition() async {
    if (kIsWeb) return null;
    return Geolocator.getLastKnownPosition();
  }

  Future<void> _requestLocationInternal() async {
    state = state.copyWith(loading: true);

    // On web, isLocationServiceEnabled() is unreliable and often false even
    // after the user grants browser location access. Still try GPS.
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled && !kIsWeb) {
      final lastKnown = await _lastKnownPosition();
      if (lastKnown != null) {
        state = LocationState(
          position: lastKnown,
          permissionGranted: true,
          loading: false,
          problem: LocationProblem.off,
        );
        return;
      }
      state = state.copyWith(
        loading: false,
        permissionGranted: false,
        problem: LocationProblem.off,
      );
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      state = state.copyWith(
        loading: false,
        permissionGranted: false,
        problem: LocationProblem.blocked,
      );
      return;
    }

    if (permission == LocationPermission.denied) {
      state = state.copyWith(
        loading: false,
        permissionGranted: false,
        problem: LocationProblem.notAllowed,
      );
      return;
    }

    try {
      final lastKnown = await _lastKnownPosition();
      if (lastKnown != null) {
        state = LocationState(
          position: lastKnown,
          permissionGranted: true,
          loading: true,
        );
      }

      Position? position;
      var stale = false;
      try {
        // Web: the browser permission prompt eats into the time limit, so give
        // it longer before falling back.
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: kIsWeb ? 30 : 15),
          ),
        );
      } catch (_) {
        // Low-accuracy retry rescues browsers/emulators that miss the first fix.
        try {
          position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.lowest,
              timeLimit: Duration(seconds: 10),
            ),
          );
        } catch (_) {
          stale = true;
          position = lastKnown ?? await _lastKnownPosition();
        }
      }

      if (position != null) {
        state = LocationState(
          position: position,
          permissionGranted: true,
          loading: false,
          problem: stale ? LocationProblem.notFound : null,
        );
        return;
      }

      // Permission granted but no GPS fix (common on emulators / some browsers).
      state = LocationState(
        position: state.position,
        permissionGranted: true,
        loading: false,
        problem: LocationProblem.notFound,
      );
    } catch (_) {
      state = state.copyWith(
        loading: false,
        permissionGranted: true,
        problem: LocationProblem.notFound,
      );
    }
  }

  /// Lightweight GPS refresh — no permission prompts if already granted.
  Future<void> refreshLocation() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }
    // Web: service-enabled check is flaky; always attempt a fresh fix.
    if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) return;

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      state = LocationState(
        position: position,
        permissionGranted: true,
        loading: false,
      );
    } catch (_) {
      final lastKnown = await _lastKnownPosition();
      if (lastKnown != null) {
        state = LocationState(
          position: lastKnown,
          permissionGranted: true,
          loading: false,
        );
      }
    }
  }

  Future<void> startPeriodicTracking({
    Duration interval = const Duration(minutes: 3),
  }) async {
    stopPeriodicTracking();
    // Set before the first wait, so stopping during it really stops.
    _trackingTimer = Timer.periodic(interval, (_) {
      unawaited(refreshLocation());
    });
    await requestLocation();
  }

  void stopPeriodicTracking() {
    _trackingTimer?.cancel();
    _trackingTimer = null;
  }

  @override
  void dispose() {
    stopPeriodicTracking();
    super.dispose();
  }
}

final locationProvider =
    StateNotifierProvider<LocationNotifier, LocationState>((ref) {
  return LocationNotifier();
});
