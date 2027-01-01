import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/utils/open_link.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/saved_page.dart';
import '../../../shared/widgets/money_row.dart';
import '../../../shared/widgets/sum_card.dart';
import '../../../core/theme/app_colors.dart';

/// One order: what was bought, and how the bill adds up.
class OrderScreen extends StatelessWidget {
  const OrderScreen({super.key, required this.id});

  final String id;

  FarmerOrder? _find(List<FarmerOrder> orders) =>
      orders.where((o) => o.id == id).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return SavedPage<List<FarmerOrder>>(
      title: l10n.ordersAndBills,
      main: farmerOrdersProvider,
      empty: (_, orders) => _find(orders) == null
          ? ShineEmptyState(
              icon: Icons.receipt_long_rounded,
              title: l10n.notHereAnyMore,
            )
          : null,
      children: (context, orders) {
        final order = _find(orders)!;
        final cancelled = order.status == OrderStatus.cancelled;
        return [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.orderNumber(order.number),
                  style: text.headlineSmall,
                ),
                Text(shortDay(context, order.placedAt), style: text.bodyLarge),
                const SizedBox(height: AppSpacing.sm),
                switch (order.status) {
                  OrderStatus.placed => ShineTag(
                      label: l10n.orderPlaced,
                      tone: ShineTone.waiting,
                      icon: Icons.schedule_rounded,
                    ),
                  OrderStatus.delivered => ShineTag(
                      label: l10n.orderDelivered,
                      tone: ShineTone.done,
                      icon: Icons.check_circle_rounded,
                    ),
                  OrderStatus.cancelled => ShineTag(
                      label: l10n.cancelledLabel,
                      icon: Icons.cancel_rounded,
                    ),
                },
              ],
            ),
          ),
          SectionHeader(title: l10n.whatYouOrdered),
          RowGroup(
            children: [
              for (final item in order.items)
                MoneyRow(
                  color: AppColors.chart3,
                  icon: Icons.inventory_2_rounded,
                  title: item.name,
                  line: '${item.count} × ${item.pack}',
                  amount: rupees(item.total),
                ),
            ],
          ),
          if (!cancelled) ...[
            SectionHeader(title: l10n.billLabel),
            SumCard(
              lines: [
                (l10n.priceOfItems, rupees(order.subtotal)),
                if (order.discount > 0)
                  (l10n.discountLabel, '− ${rupees(order.discount)}'),
                if (order.pointsUsed > 0)
                  (
                    l10n.pointsUsed(order.pointsUsed),
                    '− ${rupees(order.pointsValue)}',
                  ),
                if (order.discount > 0 || order.pointsUsed > 0)
                  (l10n.total, rupees(order.total)),
                (l10n.paidLabel, '− ${rupees(order.paid)}'),
              ],
              result: order.due > 0
                  ? (l10n.stillToPay, rupees(order.due))
                  : (l10n.allPaid, rupees(0)),
            ),
          ],
          if (order.billUrl != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ShineSecondaryButton(
                icon: Icons.description_rounded,
                label: l10n.openBill,
                onPressed: () => openLink(context, order.billUrl!),
              ),
            ),
        ];
      },
    );
  }
}
