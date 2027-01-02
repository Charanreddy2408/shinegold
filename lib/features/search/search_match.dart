import 'dart:math' as math;

import '../../data/models/executive.dart';
import '../../data/models/farm.dart';
import '../../data/models/visit.dart';

/// How well [text] answers [query]: 0 for no match, higher is better.
///
/// Every word must be there. A name that starts with the query comes first.
int matchScore(String query, String text) {
  final q = query.trim().toLowerCase();
  final t = text.toLowerCase();
  if (q.isEmpty) return 0;
  if (t.startsWith(q)) return 3;
  final words = q.split(RegExp(r'\s+'));
  if (!words.every(t.contains)) return 0;
  return words.every((w) => t.startsWith(w) || t.contains(' $w')) ? 2 : 1;
}

/// Matches a phone number however it is written: `+91 99887 76655` is found by
/// `99887` and by `9988776655`.
bool matchesPhone(String query, String phone) {
  final wanted = query.replaceAll(RegExp(r'[\s\-+()]'), '');
  if (wanted.length < 3 || int.tryParse(wanted) == null) return false;
  return phone.replaceAll(RegExp(r'\D'), '').contains(wanted);
}

List<T> _best<T>(Iterable<T> items, int Function(T) score) {
  final scored = [
    for (final (i, item) in items.indexed)
      if (score(item) case final s when s > 0) (item, s, i),
  ]..sort((a, b) => a.$2 != b.$2 ? b.$2 - a.$2 : a.$3 - b.$3);
  return [for (final (item, _, _) in scored) item];
}

/// Farms found by name, place or crop.
List<Farm> findFarms(List<Farm> farms, String query) => _best(
      farms,
      (f) => matchScore(query, f.name) * 2 +
          matchScore(query, '${f.location} ${f.crop}').clamp(0, 1),
    );

/// Farms found by their farmer's name or phone number.
List<Farm> findFarmers(List<Farm> farms, String query) => _best(
      farms.where((f) => f.farmer.id.isNotEmpty),
      (f) => matchesPhone(query, f.farmer.mobile)
          ? 3
          : matchScore(query, f.farmer.name),
    );

/// People of the team found by name, ID or phone number.
List<Executive> findTeam(List<Executive> team, String query) => _best(
      team,
      (e) => matchesPhone(query, e.mobile)
          ? 3
          : math.max(
              matchScore(query, e.name),
              matchScore(query, e.employeeId),
            ),
    );

/// Visits found by farm name, newest first as given.
List<Visit> findVisits(List<Visit> visits, String query) =>
    [for (final v in visits) if (matchScore(query, v.farmName) > 0) v];
