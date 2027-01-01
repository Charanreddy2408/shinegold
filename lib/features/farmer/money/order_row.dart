import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/money_row.dart';
import '../../../core/theme/app_colors.dart';

/// One order and its bill. Says only what is unusual: money still to pay, or
/// that it was cancelled.
class OrderRow extends StatelessWidget {
  const OrderRow({super.key, required this.order});

  final FarmerOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cancelled = order.status == OrderStatus.cancelled;
    final delivered = order.status == OrderStatus.delivered;
    return MoneyRow(
      color: AppColors.chart3,
      icon: Icons.receipt_long_rounded,
      title: [for (final item in order.items) item.name].take(2).join(', '),
      line: '${delivered ? l10n.orderDelivered : l10n.orderPlaced} · '
          '${shortDay(context, order.placedAt)}',
      amount: rupees(order.total),
      tag: cancelled
          ? ShineTag(label: l10n.cancelledLabel, icon: Icons.cancel_rounded)
          : order.due > 0
              ? ShineTag(
                  label: l10n.amountToPay(rupees(order.due)),
                  tone: ShineTone.waiting,
                  icon: Icons.schedule_rounded,
                )
              : null,
      onTap: () => unawaited(context.push(AppRoutes.farmerOrder(order.id))),
    );
  }
}
