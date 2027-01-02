import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/enums.dart';
import '../../data/models/executive.dart';
import '../../data/models/farm.dart';
import '../../data/models/password_reset_request.dart';
import '../../data/models/visit.dart';
import '../../core/network/json_helpers.dart';
import 'farm_data.dart';
import 'repository_providers.dart';
import 'saved_data.dart';

/// The admin tab on screen (0 = dashboard).
final adminTabIndexProvider = StateProvider.autoDispose<int>((ref) => 0);

/// What the farm list is narrowed to. Kept here so the dashboard can open the
/// list on the farms it is talking about.
final adminFarmFilterProvider = StateProvider.autoDispose<QuickFarmFilter>(
  (ref) => QuickFarmFilter.all,
);

/// A month the dashboard asks the Harvests tab to open on. Each tap is a new
/// one, so the same month can be asked for twice.
class HarvestMonth {
  HarvestMonth(this.month);

  final DateTime month;
}

final harvestMonthProvider = StateProvider<HarvestMonth?>((ref) => null);

/// Counts for the whole company.
final SavedProvider<DashboardStats> adminStatsProvider = StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) => ref.read(dashboardRepositoryProvider).getStats(),
  ),
);

/// How far back a graph looks.
enum TrendSpan {
  weeks(8),
  months(6);

  const TrendSpan(this.count);

  final int count;

  /// The first day of each week or month up to [now], oldest first.
  List<DateTime> starts(DateTime now) => [
        for (var back = count - 1; back >= 0; back--)
          this == weeks
              ? DateTime(now.year, now.month, now.day - now.weekday + 1 - 7 * back)
              : DateTime(now.year, now.month - back),
      ];

  DateTime lastDay(DateTime start) => this == weeks
      ? DateTime(start.year, start.month, start.day + 6)
      : DateTime(start.year, start.month + 1, 0);
}

/// What was added since Monday, for the whole company.
final SavedProvider<DashboardStats> adminWeekProvider = StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) {
      final start = TrendSpan.weeks.starts(DateTime.now()).last;
      return ref
          .read(dashboardRepositoryProvider)
          .getStats(from: start, to: TrendSpan.weeks.lastDay(start));
    },
  ),
);

/// Every executive, blocked ones too.
final SavedProvider<List<Executive>> teamProvider = StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) => ref.read(executiveRepositoryProvider).list(),
  ),
);

/// All visits of one executive.
final executiveVisitsProvider = StateNotifierProvider.family<
    SavedNotifier<List<Visit>>, Saved<List<Visit>>, String>(
  (ref, id) => savedNotifier(
    ref,
    (_) => ref
        .read(visitRepositoryProvider)
        .getExecutiveVisits(id, const VisitFilter()),
  ),
);

/// Every farmer. Their farms come from [farmsProvider], see [farmsOfFarmer].
final SavedProvider<List<Farmer>> farmersProvider = StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) async => [
      for (final f in await ref.read(farmerRepositoryProvider).list()) f.farmer,
    ],
  ),
);

/// One farmer in full, with age and gender.
final farmerProvider = StateNotifierProvider.family<SavedNotifier<Farmer?>,
    Saved<Farmer?>, String>(
  (ref, id) => savedNotifier(
    ref,
    (_) async => (await ref.read(farmerRepositoryProvider).getById(id))?.farmer,
  ),
);

/// Every request for a new password, newest first.
final SavedProvider<List<PasswordResetRequestItem>> passwordResetsProvider =
    StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) => fetchAllPages(
      (page) => ref
          .read(authRepositoryProvider)
          .listPasswordResetRequests(page: page, pageSize: maxApiPageSize),
      idOf: (request) => request.id,
    ),
  ),
);

/// The farm list names its farmer without an id, so the mobile number is what
/// ties the two together.
List<Farm> farmsOfFarmer(Farmer farmer, Iterable<Farm> farms) {
  String digits(String mobile) {
    final all = mobile.replaceAll(RegExp(r'\D'), '');
    return all.length > 10 ? all.substring(all.length - 10) : all;
  }

  final mobile = digits(farmer.mobile);
  return [
    for (final farm in farms)
      if (mobile.isEmpty
          ? farm.farmer.name.trim() == farmer.name.trim()
          : digits(farm.farmer.mobile) == mobile)
        farm,
  ];
}

/// Farms this executive looks after.
List<Farm> farmsOfExecutive(String id, Iterable<Farm> farms) => [
      for (final farm in farms)
        if (farm.team.any((e) => e.id == id)) farm,
    ];
