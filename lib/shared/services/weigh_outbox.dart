import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/pickup.dart';

/// A weighing on its way to the server.
class WaitingWeighing {
  const WaitingWeighing(this.weighing, this.key, {this.refusal});

  final Weighing weighing;

  /// The one key that stops it being saved twice.
  final String key;

  /// Why the server did not take it. It is not sent again by itself, and not
  /// thrown away either: the crop has left the farm.
  final String? refusal;
}

/// Weighings done where there is no signal. They stay on the phone until the
/// server has them.
class WeighOutbox {
  WeighOutbox(String userId) : _key = 'weighings_$userId';

  final String _key;

  Future<Map<String, WaitingWeighing>> all() async {
    final prefs = await SharedPreferences.getInstance();
    final waiting = <String, WaitingWeighing>{};
    for (final line in prefs.getStringList(_key) ?? const <String>[]) {
      try {
        final json = jsonDecode(line) as Map<String, dynamic>;
        waiting['${json['pickup']}'] = WaitingWeighing(
          Weighing.fromJson(json['weighing'] as Map<String, dynamic>),
          '${json['key']}',
          refusal: json['refusal'] as String?,
        );
      } catch (_) {
        // One unreadable line must not hide the others.
      }
    }
    return waiting;
  }

  Future<void> add(String pickupId, WaitingWeighing weighing) async {
    final waiting = await all();
    waiting[pickupId] = weighing;
    await _write(waiting);
  }

  Future<void> remove(String pickupId) async {
    final waiting = await all();
    if (waiting.remove(pickupId) != null) await _write(waiting);
  }

  Future<void> _write(Map<String, WaitingWeighing> waiting) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, [
      for (final MapEntry(key: id, value: it) in waiting.entries)
        jsonEncode({
          'pickup': id,
          'key': it.key,
          'weighing': it.weighing.toJson(),
          if (it.refusal != null) 'refusal': it.refusal,
        }),
    ]);
  }
}
