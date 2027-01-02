import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/back_home_provider.dart';
import '../../../shared/providers/harvest_reminder_provider.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/nearby_farms_provider.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/shine_bottom_nav.dart';
import '../../search/search_sheet.dart';
import '../dashboard/admin_dashboard_screen.dart';
import '../executives/admin_executive_profile_screen.dart';
import '../executives/executives_screen.dart';
import '../farmers/farmers_screen.dart';
import '../farms/admin_farms_screen.dart';
import '../harvests/harvests_screen.dart';
import '../more/admin_more_sheet.dart';
import '../nearby/admin_nearby_farms_screen.dart';
import '../password_reset/admin_password_reset_screen.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell>
    with WidgetsBindingObserver {
  late final _location = ref.read(locationProvider.notifier);

  late final _screens = [
    const AdminDashboardScreen(),
    const AdminFarmsScreen(),
    const ExecutivesScreen(),
    const HarvestsScreen(),
  ];

  List<ShineNavItem> _buildNavItems(BuildContext context) {
    return [
      ShineNavItem(
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
        label: context.l10n.navDashboard,
      ),
      ShineNavItem(
        icon: Icons.eco_outlined,
        activeIcon: Icons.eco_rounded,
        label: context.l10n.navFarms,
      ),
      ShineNavItem(
        icon: Icons.people_outline,
        activeIcon: Icons.people_rounded,
        label: context.l10n.navTeam,
      ),
      ShineNavItem(
        icon: Icons.calendar_month_outlined,
        activeIcon: Icons.calendar_month_rounded,
        label: context.l10n.navHarvests,
      ),
      ShineNavItem(
        icon: Icons.more_horiz,
        activeIcon: Icons.more_horiz,
        label: context.l10n.navMore,
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _track();
      unawaited(ref.read(harvestReminderSyncProvider).sync());
    });
  }

  /// Nearby farms follow the admin while they travel.
  void _track() => unawaited(
        _location.startPeriodicTracking(interval: NearbyFarms.refreshEvery),
      );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _location.stopPeriodicTracking();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(harvestReminderSyncProvider).sync());
    }
  }

  Future<void> _openSearch(String words) {
    final l10n = context.l10n;
    void open(Widget page) =>
        unawaited(Navigator.of(context).push(adminPageRoute<void>(page)));
    return showSearchEverything(
      context,
      words: words,
      withVisits: false,
      onPerson: (person) => open(AdminExecutiveProfileScreen(executive: person)),
      actions: [
        SearchAction(
          icon: Icons.add_location_alt_rounded,
          label: l10n.createFarm,
          run: () => unawaited(context.push(AppRoutes.adminCreateFarm)),
        ),
        SearchAction(
          icon: Icons.forum_rounded,
          label: l10n.recordInteractionButton,
          run: () => unawaited(context.push(AppRoutes.interactionNew)),
        ),
        SearchAction(
          icon: Icons.agriculture_rounded,
          label: l10n.farmers,
          run: () => open(const FarmersScreen()),
        ),
        SearchAction(
          icon: Icons.near_me_rounded,
          label: l10n.nearbyFarms,
          run: () => open(const AdminNearbyFarmsScreen()),
        ),
        SearchAction(
          icon: Icons.lock_reset_rounded,
          label: l10n.passwordResets,
          run: () => open(const AdminPasswordResetScreen()),
        ),
        SearchAction(
          icon: Icons.storefront_rounded,
          label: l10n.storeTitle,
          run: () => unawaited(context.push(AppRoutes.store)),
        ),
        SearchAction(
          icon: Icons.local_shipping_rounded,
          label: l10n.procurement,
          run: () => unawaited(context.push(AppRoutes.procurement)),
        ),
        SearchAction(
          icon: Icons.language_rounded,
          label: l10n.changeLanguage,
          run: () => unawaited(showLanguagePicker(context)),
        ),
      ],
    );
  }

  void _openMore() {
    unawaited(showAdminMoreSheet(context, ref));
  }

  void _backHome() {
    ref.read(adminTabIndexProvider.notifier).state = 0;
    ref.read(backHomeProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context) {
    return ShineShell(
      currentIndex: ref.watch(adminTabIndexProvider),
      onSearch: _openSearch,
      onBackHome: _backHome,
      onTap: (i) {
        if (i == 4) {
          _openMore();
        } else {
          ref.read(adminTabIndexProvider.notifier).state = i;
        }
      },
      items: _buildNavItems(context),
      tabs: _screens,
    );
  }
}
