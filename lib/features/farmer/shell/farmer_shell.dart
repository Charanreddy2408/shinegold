import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/shine_bottom_nav.dart';
import '../farm/my_farm_screen.dart';
import '../home/farmer_home_screen.dart';
import '../money/money_screen.dart';
import '../profile/farmer_profile_screen.dart';
import '../shop/shop_screen.dart';

/// The farmer's five places. No search: there is little enough to see.
class FarmerShell extends ConsumerWidget {
  const FarmerShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tab = ref.watch(farmerTabProvider);
    return PopScope(
      // Back goes home first, then leaves the app.
      canPop: tab == 0,
      onPopInvokedWithResult: (left, _) {
        if (!left) ref.read(farmerTabProvider.notifier).state = 0;
      },
      child: ShineShell(
        currentIndex: tab,
        onTap: (i) => ref.read(farmerTabProvider.notifier).state = i,
        tabs: const [
          FarmerHomeScreen(),
          ShopScreen(),
          MoneyScreen(),
          MyFarmScreen(),
          FarmerProfileScreen(),
        ],
        items: [
          ShineNavItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: l10n.navHome,
          ),
          ShineNavItem(
            icon: Icons.storefront_outlined,
            activeIcon: Icons.storefront_rounded,
            label: l10n.navShop,
          ),
          ShineNavItem(
            icon: Icons.account_balance_wallet_outlined,
            activeIcon: Icons.account_balance_wallet_rounded,
            label: l10n.navMoney,
          ),
          ShineNavItem(
            icon: Icons.eco_outlined,
            activeIcon: Icons.eco_rounded,
            label: l10n.navMyFarm,
          ),
          ShineNavItem(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
