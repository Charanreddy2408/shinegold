import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen from going dark by itself, such as while a voice note is
/// recorded: a phone that locks may end the recording.
abstract final class KeepAwake {
  static void on() => _set(true);

  static void off() => _set(false);

  /// What needed the screen goes on without it where a phone refuses.
  static void _set(bool on) => unawaited(
        WakelockPlus.toggle(enable: on).catchError(
          (Object e) => debugPrint('Screen not kept on: $e'),
        ),
      );
}
