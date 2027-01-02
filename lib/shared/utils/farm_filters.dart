import '../../data/models/enums.dart';
import '../../data/models/farm.dart';
import '../../features/search/search_match.dart';
import 'farm_narrow.dart';

/// Harvest from today up to 14 days ahead.
bool harvestIsSoon(Farm farm, DateTime now) {
  if (!farm.hasHarvestDate || farm.status == FarmVisitStatus.harvested) {
    return false;
  }
  final today = DateTime(now.year, now.month, now.day);
  return !farm.harvestDate.isBefore(today) &&
      farm.harvestDate.isBefore(today.add(const Duration(days: 14)));
}

/// Narrows and orders the saved farm list on the phone, so it answers at once
/// and works with no signal.
class FarmListQuery {
  const FarmListQuery({
    this.text = '',
    this.filter = QuickFarmFilter.all,
    this.order = SortOrder.nearbyToFarthest,
    this.queued = const {},
    this.recentDays = 30,
    this.narrow = const FarmNarrow(),
    this.distances = const FarmDistances(),
    required this.now,
  });

  final String text;
  final QuickFarmFilter filter;
  final SortOrder order;

  /// Farms whose visit is finished but still waiting to be sent.
  final Set<String> queued;
  final int recentDays;

  /// From the filter button, on top of [filter] and [text].
  final FarmNarrow narrow;
  final FarmDistances distances;
  final DateTime now;

  /// The same list, narrowed to something else.
  FarmListQuery narrowed(FarmNarrow narrow, FarmDistances distances) =>
      FarmListQuery(
        text: text,
        filter: filter,
        order: order,
        queued: queued,
        recentDays: recentDays,
        narrow: narrow,
        distances: distances,
        now: now,
      );

  bool matches(Farm farm, QuickFarmFilter filter) =>
      _fits(farm, filter) && narrow.matches(farm, distances);

  bool _fits(Farm farm, QuickFarmFilter filter) => switch (filter) {
        QuickFarmFilter.all => true,
        QuickFarmFilter.toVisit =>
          farm.needsVisit && !queued.contains(farm.id),
        QuickFarmFilter.harvestSoon => harvestIsSoon(farm, now),
        QuickFarmFilter.recentlyVisited =>
          farm.lastVisited?.isAfter(now.subtract(Duration(days: recentDays))) ??
              false,
        QuickFarmFilter.completed => farm.status == FarmVisitStatus.visited ||
            farm.status == FarmVisitStatus.harvested,
        QuickFarmFilter.unassigned => farm.hasNoExecutive,
      };

  List<Farm> run(List<Farm> farms) {
    final q = text.trim();
    final found = [
      for (final farm in farms)
        if (matches(farm, filter) && (q.isEmpty || _answers(farm, q))) farm,
    ];
    int byName(Farm a, Farm b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    if (order == SortOrder.nameAsc) return found..sort(byName);
    final sign = order == SortOrder.farthestToNearby ? -1 : 1;
    return found
      ..sort((a, b) {
        final (da, db) = (a.distanceKm, b.distanceKm);
        // A farm with no known distance goes last either way.
        if (da == null || db == null) {
          return da == db ? byName(a, b) : (da == null ? 1 : -1);
        }
        return da == db ? byName(a, b) : sign * da.compareTo(db);
      });
  }

  static bool _answers(Farm farm, String q) =>
      matchesPhone(q, farm.farmer.mobile) ||
      matchScore(
            q,
            '${farm.name} ${farm.location} ${farm.crop} ${farm.farmer.name}',
          ) >
          0;
}
