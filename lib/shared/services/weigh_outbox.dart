import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/pickup.dart';

/// Weighings done where there is no signal. They stay on the phone until the
/// server has them, each with the one key that stops it being saved twice.
class WeighOutbox {
  WeighOutbox(String userId) : _key = 'weighings_$userId';

  final String _key;

  Future<Map<String, (Weighing, String)>> all() async {
    final prefs = await SharedPreferences.getInstance();
    final waiting = <String, (Weighing, String)>{};
    for (final line in prefs.getStringList(_key) ?? const <String>[]) {
      try {
        final json = jsonDecode(line) as Map<String, dynamic>;
        waiting['${json['pickup']}'] = (
          Weighing.fromJson(json['weighing'] as Map<String, dynamic>),
          '${json['key']}',
        );
      } catch (_) {
        // One unreadable line must not hide the others.
      }
    }
    return waiting;
  }

  Future<void> add(String pickupId, Weighing weighing, String key) async {
    final waiting = await all();
    waiting[pickupId] = (weighing, key);
    await _write(waiting);
  }

  Future<void> remove(String pickupId) async {
    final waiting = await all();
    if (waiting.remove(pickupId) != null) await _write(waiting);
  }

  Future<void> _write(Map<String, (Weighing, String)> waiting) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [
      for (final MapEntry(key: id, value: (weighing, key)) in waiting.entries)
        jsonEncode(
          {'pickup': id, 'key': key, 'weighing': weighing.toJson()},
        ),
    ]);
  }
}
