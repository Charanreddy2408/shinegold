import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/farmer_app.dart';
import '../../data/models/store.dart';
import '../../shared/providers/store_data.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/charts.dart';
import '../../shared/widgets/choice_row.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/saved_page.dart';
import '../../shared/widgets/stat_tile.dart';
import 'widgets/selling_graphs.dart';
import 'widgets/store_rows.dart';
import 'widgets/to_do_deck.dart';

/// Money from farmers, for the office: what to look for in the bank on top,
/// then everything that came in.
class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  PaymentStatus? _only;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SavedPage<List<StaffPayment>>(
      title: l10n.paymentsTitle,
      main: staffPaymentsProvider,
      notYet: l10n.storeNotOn,
      hero: (_, payments) => _Hero(payments),
      children: (_, payments) => payments.isEmpty
          ? [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Text(
                  l10n.noPaymentsHelp,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ]
          : _content(payments),
    );
  }

  List<Widget> _content(List<StaffPayment> payments) {
    final l10n = context.l10n;
    final month = DateTime.now().subtract(const Duration(days: 30));
    final received = [
      for (final payment in payments)
        if (payment.payment.status == PaymentStatus.paid) payment.payment,
    ];
    final recent = received.where((payment) => payment.at.isAfter(month));
    final byMethod = <PaymentMethod, int>{};
    for (final payment in recent) {
      byMethod[payment.method] =
          (byMethod[payment.method] ?? 0) + payment.amount;
    }
    return [
      StatGrid(
        children: [
          StatTile(
            icon: Icons.south_west_rounded,
            label: l10n.receivedThisMonth,
            value: recent.fold(0, (sum, payment) => sum + payment.amount),
            write: (paise) => rupees((paise / 100).round() * 100),
            color: AppColors.chart1,
          ),
          StatTile(
            icon: Icons.hourglass_top_rounded,
            label: l10n.toCheck,
            value: payments
                .where((payment) => payment.toCheck)
                .fold(0, (sum, payment) => sum + payment.payment.amount),
            write: (paise) => rupees((paise / 100).round() * 100),
            color: AppColors.chart2,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      ChoiceRow<PaymentStatus?>(
        values: [
          null,
          for (final status in [
            PaymentStatus.underReview,
            PaymentStatus.paid,
            PaymentStatus.failed,
          ])
            if (status == _only ||
                payments.any((payment) => payment.payment.status == status))
              status,
        ],
        selected: _only,
        label: (status) => switch (status) {
          null => l10n.all,
          PaymentStatus.paid => l10n.receivedLabel,
          PaymentStatus.failed => l10n.notReceivedLabel,
          _ => l10n.toCheck,
        },
        onSelected: (status) => setState(() => _only = status),
      ),
      const SizedBox(height: AppSpacing.md),
      RowGroup(
        children: [
          for (final payment in payments)
            if (_only == null || payment.payment.status == _only)
              StaffPaymentRow(key: ValueKey(payment.id), payment: payment),
        ],
      ),
      if (_only == null) ...[
        WeeklyMoney(
          title: l10n.receivedLabel,
          money: [for (final payment in received) (payment.at, payment.amount)],
        ),
        if (byMethod.length > 1)
          ChartCard(
            title: l10n.howPaid,
            margin: WeeklyMoney.margin,
            child: ShareBar(
              parts: [
                for (final method in PaymentMethod.values)
                  if (byMethod[method] case final paise?)
                    ChartPart(
                      label: paymentLook(l10n, method).$3,
                      value: paise.toDouble(),
                      color: paymentLook(l10n, method).$2,
                      text: rupeesShort(paise),
                    ),
              ],
            ),
          ),
      ],
    ];
  }
}

class _Hero extends StatelessWidget {
  const _Hero(this.payments);

  final List<StaffPayment> payments;

  @override
  Widget build(BuildContext context) {
    final toCheck = [
      for (final payment in payments.reversed)
        if (payment.toCheck) payment,
    ];
    return ToDoHero(
      title: payments.isEmpty
          ? context.l10n.noPayments
          : context.l10n.paymentsToCheck(toCheck.length),
      deck: toCheck.isEmpty ? null : PaymentDeck(payments: toCheck),
    );
  }
}
