import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/network/trouble.dart';
import '../../data/models/app_remote_config.dart';
import '../services/problem_log.dart';
import 'app_refresh_provider.dart';
import 'app_remote_config_provider.dart';

/// How the line to Shine Gold is doing right now.
@immutable
class AppHealth {
  const AppHealth({
    this.trouble,
    this.slow = false,
    this.justBack = false,
    this.checking = false,
    this.lastAnswer,
    this.took,
  });

  /// [Trouble.offline], [Trouble.server], [Trouble.maintenance] or
  /// [Trouble.outdated]. Null while everything works.
  final Trouble? trouble;

  /// A first answer that takes long: the server is waking up.
  final bool slow;

  /// The line came back a moment ago.
  final bool justBack;

  /// The person asked to look again.
  final bool checking;
  final DateTime? lastAnswer;
  final Duration? took;

  /// Nothing in the app can work until this is over.
  bool get isClosed =>
      trouble == Trouble.maintenance || trouble == Trouble.outdated;

  AppHealth _with({
    Trouble? Function()? trouble,
    bool? slow,
    bool? justBack,
    bool? checking,
    DateTime? lastAnswer,
    Duration? took,
  }) =>
      AppHealth(
        trouble: trouble == null ? this.trouble : trouble(),
        slow: slow ?? this.slow,
        justBack: justBack ?? this.justBack,
        checking: checking ?? this.checking,
        lastAnswer: lastAnswer ?? this.lastAnswer,
        took: took ?? this.took,
      );
}

final appHealthProvider =
    NotifierProvider<AppHealthNotifier, AppHealth>(AppHealthNotifier.new);

/// Notices trouble from the app's own requests, then keeps looking, less and
/// less often, until the line is back. Nobody has to press anything.
class AppHealthNotifier extends Notifier<AppHealth> {
  static const _pauses = [4, 8, 15, 30];

  Timer? _next;
  Timer? _calm;
  int _tries = 0;

  @override
  AppHealth build() {
    final watch = ref.watch(dioClientProvider).health
      ..onAnswer = _answered
      ..onFailure = _failed
      ..onSlow = _slow;
    final life = AppLifecycleListener(
      onResume: () {
        if (state.trouble != null) unawaited(_look());
      },
      onHide: () => _next?.cancel(),
    );
    ref
      ..listen(appRemoteConfigProvider, (_, config) => _configured(config))
      ..onDispose(() {
        watch
          ..onAnswer = null
          ..onFailure = null
          ..onSlow = null;
        life.dispose();
        _next?.cancel();
        _calm?.cancel();
      });
    return const AppHealth();
  }

  /// Looks now. For the button; it also happens by itself.
  Future<void> check() async {
    if (state.checking) return;
    state = state._with(checking: true);
    await _look();
    state = state._with(checking: false);
  }

  Future<void> _look() async {
    _next?.cancel();
    final answered = await ref.read(appRemoteConfigProvider.notifier).load();
    if (!answered && state.trouble != null) _lookLater();
  }

  void _lookLater() {
    _next?.cancel();
    final pause = _pauses[_tries.clamp(0, _pauses.length - 1)];
    _tries++;
    _next = Timer(Duration(seconds: pause), () => unawaited(_look()));
  }

  void _configured(AppRemoteConfig config) {
    if (config.maintenance != null) {
      _set(Trouble.maintenance);
    } else if (config.isOutdated) {
      _set(Trouble.outdated);
    } else if (state.isClosed) {
      _back();
    }
  }

  void _answered(Duration took) {
    final now = DateTime.now();
    state = state._with(slow: false, lastAnswer: now, took: took);
    if (state.trouble == Trouble.offline || state.trouble == Trouble.server) {
      _back();
    }
  }

  void _slow() {
    if (state.trouble == null) state = state._with(slow: true);
  }

  Future<void> _failed(Object error, Trouble trouble, String where) async {
    if (trouble == Trouble.maintenance || trouble == Trouble.outdated) {
      _set(trouble);
      return;
    }
    if (trouble == Trouble.server) {
      ProblemLog.instance.add('server', where);
      return;
    }
    if (trouble != Trouble.offline) return;
    // No answer at all. It is the phone's signal, or it is us.
    var signal = false;
    try {
      signal = (await Connectivity()
              .checkConnectivity()
              .timeout(const Duration(milliseconds: 500)))
          .any((kind) => kind != ConnectivityResult.none);
    } catch (_) {
      // Assume the phone, which is the usual reason in a field.
    }
    if (signal) ProblemLog.instance.add('no answer', where);
    _set(signal ? Trouble.server : Trouble.offline);
  }

  void _set(Trouble trouble) {
    _calm?.cancel();
    if (state.trouble != trouble) {
      _tries = 0;
      state = state._with(trouble: () => trouble, slow: false, justBack: false);
    }
    if (trouble != Trouble.outdated && !(_next?.isActive ?? false)) {
      _lookLater();
    }
  }

  void _back() {
    _next?.cancel();
    _tries = 0;
    state = state._with(trouble: () => null, slow: false, justBack: true);
    // Whatever is on screen is old by now.
    ref.read(appRefreshProvider.notifier).bump();
    _calm?.cancel();
    _calm = Timer(
      const Duration(seconds: 2),
      () => state = state._with(justBack: false),
    );
  }
}
