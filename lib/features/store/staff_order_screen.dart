import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/farmer_app.dart';
import '../../data/models/store.dart';
import '../../shared/motion/drawn_check.dart';
import '../../shared/motion/slide_to_confirm.dart';
import '../../shared/motion/unroll.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/store_data.dart';
import '../../shared/utils/date_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/call_button.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/link_row.dart';
import '../../shared/widgets/order_status_tag.dart';
import '../../shared/widgets/paper_slip.dart';
import '../../shared/widgets/saved_page.dart';
import '../../shared/widgets/send_sheet.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_toast.dart';

/// One order as the paper bill, and what happens to it next. Right after it
/// was placed the bill comes off the roll.
class StaffOrderScreen extends ConsumerWidget {
  const StaffOrderScreen({super.key, required this.id, this.isNew = false});

  final String id;
  final bool isNew;

  StaffOrder? _find(List<StaffOrder> orders) =>
      orders.where((order) => order.id == id).firstOrNull;

  Future<bool> _deliver(
    BuildContext context,
    WidgetRef ref,
    StaffOrder order,
  ) async {
    try {
      await ref.read(storeProvider).setStatus(order, OrderStatus.delivered);
      if (context.mounted) {
        showShineToast(
          context,
          context.l10n.orderIsDelivered(order.bill.number),
        );
      }
      return true;
    } catch (e) {
      if (context.mounted) {
        showShineToast(context, formatApiError(e), isError: true);
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isAdmin = ref.watch(userRoleProvider) == UserRole.superAdmin;
    return SavedPage<List<StaffOrder>>(
      title: l10n.billLabel,
      main: staffOrdersProvider,
      notYet: l10n.storeNotOn,
      empty: (_, orders) => _find(orders) == null
          ? ShineEmptyState(
              icon: Icons.receipt_long_rounded,
              title: l10n.notHereAnyMore,
            )
          : null,
      bottom: (_, orders) {
        final order = _find(orders);
        return order == null
            ? null
            : SlideAction(
                show: order.toDeliver,
                label: l10n.markDelivered,
                onConfirmed: () => _deliver(context, ref, order),
              );
      },
      children: (_, orders) {
        final order = _find(orders)!;
        // The office may still take back what was delivered.
        final canCancel = order.toDeliver || (isAdmin && !order.cancelled);
        return [
          if (isNew)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: Column(
                spacing: AppSpacing.sm,
                children: [
                  const DrawnCheck(),
                  Text(
                    l10n.orderSaved(order.bill.number),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Unroll(isNew: isNew, child: _Bill(order)),
          ),
          RowGroup(
            children: [
              if (!order.cancelled && order.bill.due > 0)
                LinkRow(
                  icon: Icons.payments_rounded,
                  color: AppColors.chart2,
                  title: l10n.recordPayment,
                  line: l10n.amountToPay(rupees(order.bill.due)),
                  onTap: () => unawaited(
                    context.push(AppRoutes.storePay(farmId: order.farmId)),
                  ),
                ),
              FarmRow(
                id: order.farmId,
                name: order.farmName,
                line: order.farmerName,
                hero: false,
                onTap: () => unawaited(
                  context.push(
                    AppRoutes.farmDetail.replaceFirst(':id', order.farmId),
                  ),
                ),
              ),
            ],
          ),
          if (canCancel)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                onPressed: () => unawaited(
                  showSureSheet(
                    context,
                    title: l10n.cancelOrder,
                    help: l10n.cancelOrderHelp,
                    send: () => ref
                        .read(storeProvider)
                        .setStatus(order, OrderStatus.cancelled),
                    done: l10n.orderIsCancelled(order.bill.number),
                  ),
                ),
                child: Text(l10n.cancelOrder),
              ),
            ),
        ];
      },
    );
  }
}

class _Bill extends StatelessWidget {
  const _Bill(this.order);

  final StaffOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final bill = order.bill;
    return PaperSlip(
      title: l10n.orderNumber(bill.number),
      line: shortDay(context, bill.placedAt),
      children: [
        Row(
          spacing: AppSpacing.md,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  Text(order.farmerName, style: text.titleLarge),
                  OrderStatusTag(bill.status),
                ],
              ),
            ),
            if (order.farmerMobile.isNotEmpty)
              CallButton(name: order.farmerName, phone: order.farmerMobile),
          ],
        ),
        const SlipDashes(),
        for (final item in bill.items)
          SlipLine(
            '${item.name}\n${item.count} × ${item.pack}',
            rupees(item.total),
          ),
        const SlipDashes(),
        if (bill.total != bill.subtotal)
          SlipLine(l10n.priceOfItems, rupees(bill.subtotal)),
        if (bill.discount > 0)
          SlipLine(l10n.discountLabel, '− ${rupees(bill.discount)}'),
        if (bill.pointsUsed > 0)
          SlipLine(
            l10n.pointsUsed(bill.pointsUsed),
            '− ${rupees(bill.pointsValue)}',
          ),
        SlipLine(l10n.total, rupees(bill.total), strong: true),
        if (!order.cancelled) ...[
          if (bill.due == 0)
            SlipLine(l10n.allPaid, '✓')
          else if (bill.paid > 0) ...[
            SlipLine(l10n.paidLabel, '− ${rupees(bill.paid)}'),
            SlipLine(l10n.stillToPay, rupees(bill.due), strong: true),
          ],
        ],
        if (order.placedBy.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.writtenByName(order.placedBy),
            style: text.bodyMedium,
          ),
        ],
      ],
    );
  }
}
