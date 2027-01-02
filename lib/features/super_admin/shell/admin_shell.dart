import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../shared/motion/behind_opening.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/back_home_provider.dart';
import '../../../shared/providers/harvest_reminder_provider.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/nearby_farms_provider.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/plus_menu.dart';
import '../../../shared/widgets/shine_bottom_nav.dart';
import '../../search/search_sheet.dart';
import '../dashboard/admin_dashboard_screen.dart';
import '../executives/add_executive_sheet.dart';
import '../executives/admin_executive_profile_screen.dart';
import '../executives/executives_screen.dart';
import '../farmers/farmers_screen.dart';
import '../farms/admin_farms_screen.dart';
import '../harvests/harvests_screen.dart';
import '../nearby/admin_nearby_farms_screen.dart';
import '../password_reset/admin_password_reset_screen.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell>
    with WidgetsBindingObserver {
  late final LocationNotifier _location;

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
    ];
  }

  @override
  void initState() {
    super.initState();
    _location = ref.read(locationProvider.notifier);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Asking for leave has no place in the opening.
      unawaited(
        BehindOpening.withLeave(context, _location.isAllowed(), _track),
      );
      BehindOpening.whenOpen(context, () {
        if (!mounted) return;
        unawaited(ref.read(harvestReminderSyncProvider).sync());
      });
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
      onPerson: (person) =>
          open(AdminExecutiveProfileScreen(executive: person)),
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

  PlusMenu _plus() {
    final l10n = context.l10n;
    void go(String page) => unawaited(context.push(page));
    void open(Widget page) =>
        unawaited(Navigator.of(context).push(adminPageRoute<void>(page)));
    return PlusMenu(
      add: [
        PlusAction(
          icon: Icons.add_location_alt_rounded,
          word: l10n.plusFarm,
          title: l10n.createFarm,
          run: () => go(AppRoutes.adminCreateFarm),
        ),
        PlusAction(
          icon: Icons.person_add_alt_1_rounded,
          word: l10n.plusExecutive,
          title: l10n.addExecutive,
          run: () => unawaited(addExecutive(context, ref)),
        ),
        PlusAction(
          icon: Icons.forum_rounded,
          word: l10n.plusLead,
          title: l10n.recordInteractionButton,
          run: () => go(AppRoutes.interactionNew),
        ),
        PlusAction(
          icon: Icons.local_mall_rounded,
          word: l10n.plusOrder,
          title: l10n.newOrder,
          run: () => go(AppRoutes.storeNewOrder()),
        ),
        PlusAction(
          icon: Icons.local_shipping_rounded,
          word: l10n.plusPickup,
          title: l10n.planPickup,
          run: () => go(AppRoutes.procurementNew),
        ),
      ],
      open: [
        PlusPlace(
          icon: Icons.near_me_rounded,
          title: l10n.nearbyFarms,
          run: () => open(const AdminNearbyFarmsScreen()),
        ),
        PlusPlace(
          icon: Icons.agriculture_rounded,
          title: l10n.farmers,
          run: () => open(const FarmersScreen()),
        ),
        PlusPlace(
          icon: Icons.forum_rounded,
          title: l10n.interactions,
          run: () => go(AppRoutes.interactions),
        ),
        PlusPlace(
          icon: Icons.storefront_rounded,
          title: l10n.storeTitle,
          run: () => go(AppRoutes.store),
        ),
        PlusPlace(
          icon: Icons.local_shipping_rounded,
          title: l10n.procurement,
          run: () => go(AppRoutes.procurement),
        ),
        PlusPlace(
          icon: Icons.lock_reset_rounded,
          title: l10n.passwordResets,
          run: () => open(const AdminPasswordResetScreen()),
        ),
      ],
    );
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
      onTap: (i) => ref.read(adminTabIndexProvider.notifier).state = i,
      plus: _plus,
      items: _buildNavItems(context),
      tabs: _screens,
    );
  }
}
