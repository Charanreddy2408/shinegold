import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/theme/app_spacing.dart';
import '../providers/location_provider.dart';
import '../utils/l10n_ext.dart';

/// Says why the phone does not know where it is, with the button that puts it
/// right. Some of it can only be done in the phone's own settings, so it looks
/// again when the person comes back from there.
class LocationAsk extends ConsumerStatefulWidget {
  const LocationAsk({
    super.key,
    required this.onLocate,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.xs,
      AppSpacing.sm,
    ),
  });

  final Future<void> Function() onLocate;
  final EdgeInsets padding;

  @override
  ConsumerState<LocationAsk> createState() => _LocationAskState();
}

class _LocationAskState extends ConsumerState<LocationAsk> {
  bool _inSettings = false;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onResume: () {
        if (!_inSettings) return;
        _inSettings = false;
        unawaited(widget.onLocate());
      },
    );
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _putRight(LocationProblem? problem) async {
    final open = switch (problem) {
      LocationProblem.off => Geolocator.openLocationSettings,
      LocationProblem.blocked => Geolocator.openAppSettings,
      _ => null,
    };
    if (open == null || kIsWeb) return widget.onLocate();
    _inSettings = true;
    _inSettings = await open().catchError((Object _) => false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final problem = ref.watch(locationProvider.select((l) => l.problem));
    return Padding(
      padding: widget.padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              switch (problem) {
                null => l10n.turnOnLocationForNearest,
                LocationProblem.off => l10n.locationIsOff,
                LocationProblem.notAllowed ||
                LocationProblem.blocked =>
                  l10n.locationNotAllowed,
                LocationProblem.notFound => l10n.locationNotFound,
              },
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          TextButton(
            onPressed: () => unawaited(_putRight(problem)),
            child: Text(
              problem == LocationProblem.notFound
                  ? l10n.retry
                  : l10n.turnOnLabel,
            ),
          ),
        ],
      ),
    );
  }
}
