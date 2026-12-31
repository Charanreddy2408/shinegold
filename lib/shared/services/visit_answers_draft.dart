import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps half-finished visit answers on the phone, so a closed app or a flat
/// battery does not mean asking the farmer everything again.
class VisitAnswersDraft {
  VisitAnswersDraft({required String userId, required String farmId})
      : _key = 'visit_answers_${userId}_$farmId';

  /// Older answers are about another visit.
  static const maxAge = Duration(hours: 24);

  final String _key;

  Future<Map<String, dynamic>> load({DateTime? now}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return {};
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final at = DateTime.parse(json['at'] as String);
      if ((now ?? DateTime.now()).difference(at) > maxAge) {
        await prefs.remove(_key);
        return {};
      }
      return json['answers'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Visit draft not read: $e');
      return {};
    }
  }

  Future<void> save(Map<String, dynamic> answers) async {
    if (answers.isEmpty) return clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode({
          'at': DateTime.now().toIso8601String(),
          'answers': answers,
        }),
      );
    } catch (e) {
      debugPrint('Visit draft not saved: $e');
    }
  }

  Future<void> clear() async {
    try {
      await (await SharedPreferences.getInstance()).remove(_key);
    } catch (e) {
      debugPrint('Visit draft not cleared: $e');
    }
  }
}
