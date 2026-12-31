import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/saved_replies.dart';

/// Data for a screen, with how old it is and whether the last try failed.
@immutable
class Saved<T> {
  const Saved({this.data, this.at, this.error, this.refreshing = false});

  final T? data;

  /// When [data] came from the server.
  final DateTime? at;

  /// Why the last refresh failed. [data] may still be there to show.
  final Object? error;
  final bool refreshing;

  /// Nothing to show yet: the only time a loading shape is right.
  bool get isFirstLoad => data == null && error == null && at == null;

  /// The line under a list's title. None when the list could not be loaded:
  /// "0 farms" would not be true.
  String? caption({required String loading, required String loaded}) =>
      isFirstLoad ? loading : (data == null ? null : loaded);
}

/// Shows saved data first, refreshes behind it, and makes changes at once.
class SavedNotifier<T> extends StateNotifier<Saved<T>> {
  SavedNotifier(this._replies, this._load) : super(Saved<T>());

  final SavedReplies _replies;
  final Future<T> Function() _load;

  int _run = 0;

  /// Whether anything has asked for this data yet.
  bool get hasStarted => _run > 0;
  int _changes = 0;

  /// Loads unless it is already loading or newer than [maxAge]. Safe to call
  /// often, such as when a finger lands on a farm.
  Future<void> ensure({Duration maxAge = const Duration(minutes: 1)}) async {
    final at = state.at;
    if (state.refreshing) return;
    if (at != null &&
        state.error == null &&
        DateTime.now().difference(at) < maxAge) {
      return;
    }
    await refresh();
  }

  Future<void> refresh() async {
    final run = ++_run;
    state = Saved(data: state.data, at: state.at, refreshing: true);

    // Reads the saved copy while the request is already on its way.
    final fresh = Future.sync(_load).then<(T?, Object?)>(
      (data) => (data, null),
      onError: (Object e) => (null, e),
    );
    if (state.data == null && !AppConfig.useMockData) {
      final saved = await _replies.read(_load);
      if (!_isCurrent(run)) return;
      if (saved != null && state.data == null) {
        state = Saved(data: saved.data, at: saved.at, refreshing: true);
      }
    }

    final (data, error) = await fresh;
    if (!_isCurrent(run)) return;
    state = error == null
        ? Saved(data: data, at: DateTime.now())
        : Saved(data: state.data, at: state.at, error: error);
  }

  /// Shows the change now, then sends it. If sending fails the old data comes
  /// back and the error is thrown for the screen to explain.
  Future<void> change({
    required T Function(T current) apply,
    required Future<void> Function() send,
  }) async {
    final before = state;
    final current = before.data;
    _changes++;
    _run++; // A refresh already on its way would bring the old value back.
    if (current != null) state = Saved(data: apply(current), at: before.at);
    try {
      await send();
      _changes--;
    } catch (_) {
      _changes--;
      if (mounted) state = Saved(data: before.data, at: before.at);
      rethrow;
    }
    if (mounted && _changes == 0) await refresh();
  }

  bool _isCurrent(int run) => mounted && run == _run;
}

final savedRepliesProvider = Provider<SavedReplies>(
  (ref) => ref.watch(dioClientProvider).savedReplies,
);
