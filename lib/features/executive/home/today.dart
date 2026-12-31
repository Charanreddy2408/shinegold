import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../data/models/pending_visit.dart';
import '../../../data/models/visit.dart';

/// What an executive has done today and what still needs a visit, counted from
/// their own farms and visits.
class Today {
  const Today({
    required this.done,
    required this.toVisit,
    required this.harvestSoon,
  });

  /// [queued] are visits finished on this phone but not sent yet.
  factory Today.from({
    required List<Farm> farms,
    List<Visit> visits = const [],
    List<PendingVisit> queued = const [],
    required DateTime now,
  }) {
    bool isToday(DateTime? at) {
      final local = at?.toLocal();
      return local != null &&
          local.year == now.year &&
          local.month == now.month &&
          local.day == now.day;
    }

    final done = {
      for (final v in visits)
        if (v.status == VisitStatus.completed && isToday(v.endedAt)) v.farmId,
      for (final v in queued)
        if (isToday(v.checkoutAt)) v.farmId,
    };
    final finished = {...done, for (final v in queued) v.farmId};

    final toVisit = [
      for (final farm in farms)
        if (farm.needsVisit && !finished.contains(farm.id)) farm,
    ]..sort(_byTurn);

    final limit = now.add(const Duration(days: 14));
    final startOfDay = DateTime(now.year, now.month, now.day);
    final harvestSoon = [
      for (final farm in farms)
        if (farm.hasHarvestDate &&
            farm.status != FarmVisitStatus.harvested &&
            !farm.harvestDate.isBefore(startOfDay) &&
            farm.harvestDate.isBefore(limit))
          farm,
    ]..sort((a, b) => a.harvestDate.compareTo(b.harvestDate));

    return Today(
      done: done.length,
      toVisit: toVisit,
      harvestSoon: harvestSoon,
    );
  }

  /// Farms visited today.
  final int done;

  /// Farms that need a visit now, the next one first.
  final List<Farm> toVisit;

  /// Farms with harvest in the next 14 days, soonest first.
  final List<Farm> harvestSoon;

  int get total => done + toVisit.length;

  /// A visit already started, then the nearest, then the longest wait.
  static int _byTurn(Farm a, Farm b) {
    int started(Farm f) => f.status == FarmVisitStatus.ongoing ? 0 : 1;
    final byStarted = started(a) - started(b);
    if (byStarted != 0) return byStarted;
    final (da, db) = (a.distanceKm, b.distanceKm);
    if (da != null && db != null && da != db) return da.compareTo(db);
    if ((da == null) != (db == null)) return da == null ? 1 : -1;
    final (la, lb) = (a.lastVisited, b.lastVisited);
    if (la != null && lb != null && la != lb) return la.compareTo(lb);
    if ((la == null) != (lb == null)) return la == null ? -1 : 1;
    return a.name.compareTo(b.name);
  }
}
