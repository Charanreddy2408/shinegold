import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps a half-finished form on the phone, so a closed app or a flat battery
/// does not mean asking the farmer everything again.
class AnswersDraft {
  AnswersDraft.visit({required String userId, required String farmId})
      : _key = 'visit_answers_${userId}_$farmId',
        maxAge = const Duration(hours: 24);

  AnswersDraft.newFarm({required String userId})
      : _key = 'new_farm_$userId',
        maxAge = const Duration(days: 7);

  AnswersDraft.lead({required String userId, required String leadId})
      : _key = 'lead_${userId}_$leadId',
        maxAge = const Duration(days: 7);

  AnswersDraft.weighing({required String userId, required String pickupId})
      : _key = 'weighing_${userId}_$pickupId',
        maxAge = const Duration(days: 2);

  final String _key;

  /// Older answers are about something else.
  final Duration maxAge;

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
      debugPrint('Draft not read: $e');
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
      debugPrint('Draft not saved: $e');
    }
  }

  Future<void> clear() async {
    try {
      await (await SharedPreferences.getInstance()).remove(_key);
    } catch (e) {
      debugPrint('Draft not cleared: $e');
    }
  }
}
