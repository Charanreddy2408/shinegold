import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/farmer_app.dart';
import '../../../data/models/store.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/money_row.dart';
import '../../../shared/widgets/status_chip.dart';

/// What is in an order, on one line.
String itemsLine(FarmerOrder order) =>
    [for (final item in order.items) '${item.count} × ${item.name}'].join(', ');

(IconData, Color, String) paymentLook(
  AppLocalizations l10n,
  PaymentMethod method,
) =>
    switch (method) {
      PaymentMethod.online => (
          Icons.smartphone_rounded,
          AppColors.chart1,
          l10n.methodOnline,
        ),
      PaymentMethod.bankDeposit => (
          Icons.account_balance_rounded,
          AppColors.chart3,
          l10n.methodBank,
        ),
      PaymentMethod.upi => (
          Icons.qr_code_2_rounded,
          AppColors.chart5,
          'UPI',
        ),
      PaymentMethod.other => (
          Icons.payments_rounded,
          AppColors.chart2,
          l10n.methodCash,
        ),
    };

/// Whose order, what is in it, and what is unusual about it.
class StaffOrderRow extends StatelessWidget {
  const StaffOrderRow({super.key, required this.order, this.inFarm = false});

  final StaffOrder order;

  /// On the farm's own page nobody has to be told whose it is.
  final bool inFarm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bill = order.bill;
    final day = dayName(context, bill.placedAt);
    final packs = bill.items.fold(0, (sum, item) => sum + item.count);
    return MoneyRow(
      icon: Icons.shopping_bag_rounded,
      color: inFarm ? AppColors.chart3 : AppColors.identity(order.farmId),
      title: inFarm ? day : order.farmerName,
      line: inFarm
          ? [for (final item in bill.items) item.name].join(', ')
          : '$day · ${l10n.packsInOrder(packs)}',
      amount: rupees(bill.total),
      tag: order.cancelled
          ? ShineTag(label: l10n.cancelledLabel, icon: Icons.cancel_rounded)
          : bill.due > 0
              ? ShineTag(
                  label: l10n.amountToPay(rupees(bill.due)),
                  tone: ShineTone.waiting,
                  icon: Icons.schedule_rounded,
                )
              : null,
      onTap: () => unawaited(context.push(AppRoutes.storeOrder(order.id))),
    );
  }
}

class StaffPaymentRow extends StatelessWidget {
  const StaffPaymentRow({super.key, required this.payment});

  final StaffPayment payment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (icon, color, name) = paymentLook(l10n, payment.payment.method);
    return MoneyRow(
      icon: icon,
      color: color,
      title: payment.farmerName,
      line: '${dayName(context, payment.payment.at)} · $name',
      amount: rupees(payment.payment.amount),
      isIn: payment.payment.status == PaymentStatus.paid,
      onTap: () => unawaited(context.push(AppRoutes.storePayment(payment.id))),
    );
  }
}
