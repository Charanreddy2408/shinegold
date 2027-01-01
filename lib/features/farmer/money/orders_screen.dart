import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/saved_page.dart';
import 'order_row.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return SavedPage<List<FarmerOrder>>(
      title: l10n.ordersAndBills,
      main: farmerOrdersProvider,
      empty: (context, orders) => orders.isEmpty
          ? ShineEmptyState(
              icon: Icons.receipt_long_rounded,
              title: l10n.noOrders,
              subtitle: l10n.noOrdersHelp,
              action: ShineSecondaryButton(
                label: l10n.openShop,
                onPressed: () {
                  ref.read(farmerTabProvider.notifier).state = 1;
                  Navigator.of(context).maybePop();
                },
              ),
            )
          : null,
      children: (_, orders) => [
        const SizedBox(height: AppSpacing.sm),
        RowGroup(
          children: [for (final order in orders) OrderRow(order: order)],
        ),
      ],
    );
  }
}
