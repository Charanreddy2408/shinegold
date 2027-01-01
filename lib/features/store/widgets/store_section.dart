import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/providers/store_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/not_on_yet.dart';
import '../../../shared/widgets/quick_action.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/stat_tile.dart';
import 'owes_line.dart';
import 'store_rows.dart';

/// The shop on a farm's own page: what can be done for this farmer, and their
/// last orders. Not there at all until the server has orders.
class StoreSection extends ConsumerStatefulWidget {
  const StoreSection({super.key, required this.farmId, required this.farmer});

  final String farmId;
  final String farmer;

  @override
  ConsumerState<StoreSection> createState() => _StoreSectionState();
}

class _StoreSectionState extends ConsumerState<StoreSection> {
  static const _shown = 3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(staffOrdersProvider.notifier).ensure());
      unawaited(ref.read(standingProvider(widget.farmId).notifier).ensure());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(staffOrdersProvider);
    final all = saved.data;
    if (all == null && (saved.error == null || NotOnYet.isWhy(saved.error))) {
      return const SizedBox.shrink();
    }
    final farmId = widget.farmId;
    final orders = [
      for (final order in all ?? const [])
        if (order.farmId == farmId) order,
    ];
    final owes = ref.watch(standingProvider(farmId)).data?.toPay ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.shopAndMoney),
        StatGrid(
          children: [
            for (final (icon, label, route) in [
              (
                Icons.add_shopping_cart_rounded,
                l10n.newOrder,
                AppRoutes.storeNewOrder(farmId: farmId),
              ),
              (
                Icons.payments_rounded,
                l10n.paymentShort,
                AppRoutes.storePay(farmId: farmId),
              ),
              (
                Icons.agriculture_rounded,
                l10n.buybackLabel,
                AppRoutes.storeBuyback(farmId),
              ),
              (
                Icons.science_rounded,
                l10n.testReport,
                AppRoutes.storeReport(farmId: farmId),
              ),
            ])
              QuickAction(
                icon: icon,
                label: label,
                onTap: () => unawaited(context.push(route)),
              ),
          ],
        ),
        if (owes > 0) OwesLine(name: widget.farmer, paise: owes),
        if (orders.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          RowGroup(
            children: [
              for (final order in orders.take(_shown))
                StaffOrderRow(
                  key: ValueKey(order.id),
                  order: order,
                  inFarm: true,
                ),
            ],
          ),
        ],
      ],
    );
  }
}
