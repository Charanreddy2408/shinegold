import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/greeting_header.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../farm/farm_land_card.dart';
import '../farm/report_row.dart';
import '../money/order_row.dart';
import '../widgets/balance_card.dart';
import '../widgets/contact_card.dart';
import '../widgets/farmer_page.dart';
import '../widgets/money_row.dart';

/// What the farmer opens the app for: what they owe, what is coming to them,
/// who to call, how the farm stands, and what is new.
class FarmerHomeScreen extends ConsumerWidget {
  const FarmerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final name = ref.watch(currentUserProvider.select((u) => u?.name)) ?? '';
    final account = ref.watch(farmerAccountProvider).data;
    final buyback = ref.watch(buybackProvider).data;
    final order = ref.watch(farmerOrdersProvider).data?.firstOrNull;
    final report = ref.watch(farmReportsProvider).data?.firstOrNull;
    final farm = _nextToHarvest(account?.farms ?? const []);
    final executive = account?.executive;
    final office = account?.officeMobile;

    void openTab(int tab) => ref.read(farmerTabProvider.notifier).state = tab;

    return FarmerPage<FarmerBalance>(
      isTab: true,
      header: BrandGreetingHeader(name: name),
      main: farmerBalanceProvider,
      also: [
        farmerAccountProvider,
        buybackProvider,
        farmerOrdersProvider,
        farmReportsProvider,
      ],
      skeleton: const _Skeleton(),
      children: (context, balance) => [
        BalanceCard(
          balance: balance,
          onPay: () => unawaited(context.push(AppRoutes.farmerPay)),
        ),
        if (buyback != null && buyback.toCome > 0) ...[
          const SizedBox(height: AppSpacing.md),
          RowGroup(
            children: [
              MoneyRow(
                icon: Icons.south_west_rounded,
                title: l10n.shineGoldWillPayYou,
                line: l10n.forKgSold(kilos(buyback.unpaidKg)),
                amount: rupees(buyback.toCome),
                isIn: true,
                onTap: () => unawaited(context.push(AppRoutes.farmerBuyback)),
              ),
            ],
          ),
        ],
        if (executive != null || office != null) ...[
          const SizedBox(height: AppSpacing.md),
          ContactCard(
            name: executive?.name ?? l10n.shineGoldOffice,
            role: executive == null ? null : l10n.yourExecutive,
            mobile: executive?.mobile ?? office!,
          ),
        ],
        if (farm != null) ...[
          SectionHeader(title: l10n.navMyFarm),
          FarmLandCard(farm: farm, onTap: () => openTab(3)),
        ],
        if (order != null || report != null) ...[
          SectionHeader(title: l10n.latestLabel),
          RowGroup(
            children: [
              if (order != null) OrderRow(order: order),
              if (report != null) ReportRow(report: report),
            ],
          ),
        ],
      ],
    );
  }

  /// The farm with the nearest harvest still to come, else the first one.
  static FarmerFarm? _nextToHarvest(List<FarmerFarm> farms) {
    final today = DateUtils.dateOnly(DateTime.now());
    final waiting = [
      for (final farm in farms)
        if (farm.harvestDate?.isBefore(today) == false) farm,
    ]..sort((a, b) => a.harvestDate!.compareTo(b.harvestDate!));
    return waiting.firstOrNull ?? farms.firstOrNull;
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          spacing: AppSpacing.md,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: SkeletonBone(
                width: double.infinity,
                height: 208,
                radius: AppSpacing.radiusXl,
              ),
            ),
            RowsSkeleton(count: 1),
            RowsSkeleton(count: 2),
          ],
        ),
      );
}
