import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../search/search_sheet.dart';
import '../farms/farms_screen.dart';
import '../home/home_screen.dart';
import '../my_visits/my_visits_screen.dart';
import '../onboard_farm/onboard_farm_screen.dart';
import '../profile/executive_profile_screen.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/executive_tab_provider.dart';
import '../../../shared/providers/harvest_reminder_provider.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/visit_sync_provider.dart';
import '../../../shared/services/offline_visit_store.dart';
import '../../../shared/services/visit_sync_service.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/shine_bottom_nav.dart';

class ExecutiveShell extends ConsumerStatefulWidget {
  const ExecutiveShell({super.key});

  @override
  ConsumerState<ExecutiveShell> createState() => _ExecutiveShellState();
}

class _ExecutiveShellState extends ConsumerState<ExecutiveShell>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Keep the coordinator alive so connectivity changes drain the queue.
      ref.read(visitSyncCoordinatorProvider);
      unawaited(_bootstrapLocation());
      unawaited(_syncHarvestReminders(showSnack: true));
      unawaited(_syncOfflineVisits(showSnack: true));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncHarvestReminders());
      unawaited(_syncOfflineVisits());
    }
  }

  Future<void> _syncOfflineVisits({bool showSnack = false}) async {
    if (OfflineVisitStore.instance.pendingCount.value == 0) {
      // Still load disk queue so count is accurate after cold start.
      await OfflineVisitStore.instance.all();
      if (OfflineVisitStore.instance.pendingCount.value == 0) return;
    }

    final result = await ref.read(visitSyncCoordinatorProvider).syncNow();
    if (!mounted || !showSnack) return;
    _showSyncSnack(result);
  }

  void _showSyncSnack(VisitSyncResult result) {
    if (result.synced <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.synced == 1
                ? context.l10n.offlineVisitSynced(result.synced)
                : context.l10n.offlineVisitsSynced(result.synced),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    });
  }

  Future<void> _syncHarvestReminders({bool showSnack = false}) async {
    final count = await ref.read(harvestReminderSyncProvider).sync();
    if (!mounted || !showSnack || count <= 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count == 1
                ? context.l10n.harvestReminderScheduled(count)
                : context.l10n.harvestRemindersScheduled(count),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    });
  }

  Future<void> _bootstrapLocation() async {
    await ref.read(locationProvider.notifier).requestLocation();
    final pos = ref.read(locationProvider).position;
    final user = ref.read(currentUserProvider);
    if (user?.requiresLocationSetup == true && pos != null) {
      await ref.read(authProvider.notifier).setupHomeLocationIfNeeded(
            homeLat: pos.latitude,
            homeLng: pos.longitude,
          );
    } else if (user?.requiresLocationSetup == true) {
      await ref.read(authProvider.notifier).setupHomeLocationIfNeeded();
    }
  }

  Future<void> _openSearch() {
    final l10n = context.l10n;
    return showSearchEverything(
      context,
      withVisits: true,
      actions: [
        SearchAction(
          icon: Icons.add_location_alt_rounded,
          label: l10n.onboardFarm,
          run: () => _onTabSelected(3),
        ),
        SearchAction(
          icon: Icons.forum_rounded,
          label: l10n.addInteraction,
          run: () => unawaited(context.push(AppRoutes.interactionNew)),
        ),
        SearchAction(
          icon: Icons.near_me_rounded,
          label: l10n.farmInvitations,
          run: () => unawaited(context.push(AppRoutes.farmInvitations)),
        ),
        SearchAction(
          icon: Icons.language_rounded,
          label: l10n.changeLanguage,
          run: () => unawaited(showLanguagePicker(context)),
        ),
      ],
    );
  }

  void _onTabSelected(int index) {
    if (index == 0) {
      bumpAppRefresh(ref);
    }
    ref.read(executiveTabIndexProvider.notifier).state = index;
  }

  @override
  Widget build(BuildContext context) {
    final tabIndex = ref.watch(executiveTabIndexProvider);

    return ShineShell(
      currentIndex: tabIndex,
      onTap: _onTabSelected,
      onSearch: _openSearch,
      busy: ValueListenableBuilder<bool>(
        valueListenable: ref.watch(visitSyncCoordinatorProvider).isSyncing,
        builder: (_, syncing, __) => SoftRefreshBar(visible: syncing),
      ),
      tabs: const [
        HomeScreen(),
        FarmsScreen(),
        MyVisitsScreen(),
        OnboardFarmScreen(),
        ExecutiveProfileScreen(),
      ],
      items: [
        ShineNavItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
          label: context.l10n.navHome,
        ),
        ShineNavItem(
          icon: Icons.eco_outlined,
          activeIcon: Icons.eco_rounded,
          label: context.l10n.navFarms,
        ),
        ShineNavItem(
          icon: Icons.history_outlined,
          activeIcon: Icons.history_rounded,
          label: context.l10n.navVisits,
        ),
        ShineNavItem(
          icon: Icons.add_location_alt_outlined,
          activeIcon: Icons.add_location_alt_rounded,
          label: context.l10n.navOnboard,
        ),
        ShineNavItem(
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: context.l10n.navProfile,
        ),
      ],
    );
  }
}
