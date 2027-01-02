import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/enums.dart';
import '../../data/models/executive.dart';
import '../../data/models/farm.dart';
import '../../data/models/harvest_date_change.dart';
import '../../data/models/interaction.dart';
import '../../data/models/pending_visit.dart';
import '../../data/models/visit.dart';
import '../../data/models/visit_form.dart';
import '../services/farm_brief_cache.dart';
import '../services/offline_visit_store.dart';
import '../utils/location_coords.dart';
import 'app_refresh_provider.dart';
import 'auth_provider.dart';
import 'location_provider.dart';
import 'repository_providers.dart';
import 'saved_data.dart';

typedef SavedProvider<T> = StateNotifierProvider<SavedNotifier<T>, Saved<T>>;

/// Saved data that belongs to the signed-in person and follows app refreshes.
SavedNotifier<T> savedNotifier<T>(
  StateNotifierProviderRef<SavedNotifier<T>, Saved<T>> ref,
  Future<T> Function(String userId) load,
) {
  // A new person signing in starts from nothing.
  final userId = ref.watch(currentUserProvider.select((u) => u?.id)) ?? '';
  final notifier = SavedNotifier<T>(
    ref.watch(savedRepliesProvider),
    () => load(userId),
  );
  // Something changed elsewhere: refresh what has already been opened.
  ref.listen(appRefreshProvider, (_, __) {
    if (notifier.hasStarted) unawaited(notifier.refresh());
  });
  return notifier;
}

/// Every farm this person can see. Lists and search filter it on the phone, so
/// they work with no signal.
final SavedProvider<List<Farm>> farmsProvider = StateNotifierProvider((ref) {
  final notifier = savedNotifier(ref, (_) {
    final coords = resolveLocationCoords(
      devicePosition: ref.read(locationProvider).position,
      user: ref.read(currentUserProvider),
    );
    return ref.read(farmRepositoryProvider).getFarms(
          const FarmFilter(),
          userLat: coords.latitude,
          userLng: coords.longitude,
        );
  });
  // The first position is what puts the nearest farms on top.
  ref.listen(locationProvider.select((l) => l.position != null), (had, has) {
    if (has && had != true && notifier.hasStarted) {
      unawaited(notifier.refresh());
    }
  });
  return notifier;
});

/// Farms nearby that no one looks after yet.
final SavedProvider<List<FarmInvitation>> farmInvitationsProvider =
    StateNotifierProvider(
  (ref) => savedNotifier(ref, (_) {
    final position = ref.read(locationProvider).position;
    return ref.read(farmRepositoryProvider).getFarmInvitations(
          lat: position?.latitude,
          lng: position?.longitude,
        );
  }),
);

/// One farm in full.
final farmProvider =
    StateNotifierProvider.family<SavedNotifier<Farm?>, Saved<Farm?>, String>(
  (ref, id) => savedNotifier(ref, (_) async {
    final farm = await ref.read(farmRepositoryProvider).getFarmById(id);
    // Check-in reads the name and place from here when there is no signal.
    if (farm != null) {
      unawaited(
        FarmBriefCache.instance.save(
          id: farm.id,
          name: farm.name,
          latitude: farm.latitude,
          longitude: farm.longitude,
        ),
      );
    }
    return farm;
  }),
);

/// Every change to a farm's harvest date, newest first.
final harvestHistoryProvider = StateNotifierProvider.family<
    SavedNotifier<List<HarvestDateChange>>,
    Saved<List<HarvestDateChange>>,
    String>(
  (ref, id) => savedNotifier(
    ref,
    (_) => ref.read(farmRepositoryProvider).getHarvestDateHistory(id),
  ),
);

/// The signed-in executive's own visits.
final SavedProvider<List<Visit>> myVisitsProvider = StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (userId) => ref
        .read(visitRepositoryProvider)
        .getMyVisits(userId, const VisitFilter()),
  ),
);

/// One visit in full, for its report.
final visitProvider =
    StateNotifierProvider.family<SavedNotifier<Visit?>, Saved<Visit?>, String>(
  (ref, id) =>
      savedNotifier(ref, (_) => ref.read(visitRepositoryProvider).getVisitById(id)),
);

/// The questions of one visit. The report turns stored answers into words with
/// them.
final visitFormProvider = StateNotifierProvider.family<
    SavedNotifier<VisitFormContext>, Saved<VisitFormContext>, String>(
  (ref, id) => savedNotifier(
    ref,
    (_) => ref.read(visitRepositoryProvider).getVisitFormContext(id),
  ),
);

/// Farmers this person hopes to bring in. An admin sees those of everybody.
final SavedProvider<List<FarmerInteraction>> leadsProvider =
    StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) {
      final leads = ref.read(interactionRepositoryProvider);
      return ref.read(currentUserProvider)?.role == UserRole.superAdmin
          ? leads.listAll()
          : leads.listMine();
    },
  ),
);

/// The executive's own totals and the farms they brought in.
final SavedProvider<ExecutiveDashboard> executiveDashboardProvider =
    StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) => ref.read(dashboardRepositoryProvider).getExecutiveDashboard(),
  ),
);

/// Visits finished on this phone that the server does not have yet.
final queuedVisitsProvider =
    StateNotifierProvider<QueuedVisits, List<PendingVisit>>(
  (_) => QueuedVisits(OfflineVisitStore.instance),
);

class QueuedVisits extends StateNotifier<List<PendingVisit>> {
  QueuedVisits(this._store) : super(const []) {
    _store.pendingCount.addListener(_read);
    unawaited(_read());
  }

  final OfflineVisitStore _store;

  Future<void> _read() async {
    final visits = await _store.all();
    if (mounted) state = visits;
  }

  @override
  void dispose() {
    _store.pendingCount.removeListener(_read);
    super.dispose();
  }
}

/// Fetches a farm before it is opened: call it when a finger lands on a card,
/// and for the first few farms of the day.
void preloadFarm(WidgetRef ref, String id) {
  unawaited(ref.read(farmProvider(id).notifier).ensure());
}

/// Fetches a visit report when a finger lands on it.
void preloadVisit(WidgetRef ref, String id) {
  unawaited(ref.read(visitProvider(id).notifier).ensure());
  unawaited(ref.read(visitFormProvider(id).notifier).ensure());
}
