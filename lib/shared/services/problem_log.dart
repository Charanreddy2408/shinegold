import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One thing that went wrong: when, what, and where in the app. Never whose
/// data it was.
@immutable
class Problem {
  const Problem({required this.at, required this.what, required this.where});

  final DateTime at;
  final String what;
  final String where;

  /// Shine Gold did not answer, as against the app itself failing.
  bool get isOurs => what == 'server' || what == 'no answer';

  Map<String, dynamic> toJson() =>
      {'at': at.toIso8601String(), 'what': what, 'where': where};

  static Problem? fromJson(Object? json) {
    if (json is! Map) return null;
    final at = DateTime.tryParse('${json['at']}');
    return at == null
        ? null
        : Problem(at: at, what: '${json['what']}', where: '${json['where']}');
  }
}

/// The last few problems on this phone, newest first, so the office can be
/// told what happened instead of "it did not work".
class ProblemLog extends ValueNotifier<List<Problem>> {
  ProblemLog._() : super(const []);

  static final instance = ProblemLog._();

  static const _key = 'recent_problems';
  static const _most = 20;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = [
        for (final line in prefs.getStringList(_key) ?? const <String>[])
          Problem.fromJson(jsonDecode(line)),
      ].nonNulls;
      final now = value;
      value = [...now, ...saved.where((p) => !now.any((n) => n.at == p.at))]
          .take(_most)
          .toList();
    } catch (_) {
      // Nothing to show is fine.
    }
  }

  void add(String what, String where) {
    final last = value.firstOrNull;
    // The same thing again right away is one problem, not twenty.
    if (last != null &&
        last.what == what &&
        last.where == where &&
        DateTime.now().difference(last.at) < const Duration(minutes: 1)) {
      return;
    }
    value = [
      Problem(at: DateTime.now(), what: what, where: where),
      ...value,
    ].take(_most).toList();
    unawaited(_save());
  }

  /// Something broke in the app itself. Only the kind and the place are kept,
  /// since the words of an error can hold a name or a number.
  void crash(Object error, StackTrace? stack) {
    final line = '$stack'.split('\n').firstWhere(
          (line) => line.contains('shine_gold'),
          orElse: () => '',
        );
    final place =
        RegExp(r'shine_gold/([\w/]+\.dart)(?::| )(\d+)').firstMatch(line);
    add(
      '${error.runtimeType}',
      place == null ? 'app' : '${place[1]}:${place[2]}',
    );
  }

  Future<void> clear() async {
    value = const [];
    await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _key,
        [for (final p in value) jsonEncode(p.toJson())],
      );
    } catch (_) {
      // It is still in memory.
    }
  }
}
