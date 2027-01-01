import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/charts.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/link_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/status_chip.dart';
import '../widgets/balance_card.dart';
import '../../../shared/widgets/saved_page.dart';
import '../../../shared/widgets/money_row.dart';

/// What is owed, the ways into bills, buyback and points, and the passbook.
class MoneyScreen extends ConsumerWidget {
  const MoneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final buyback = ref.watch(buybackProvider).data;
    final points = ref.watch(pointsProvider).data;
    return SavedPage<FarmerBalance>(
      isTab: true,
      title: l10n.navMoney,
      main: farmerBalanceProvider,
      also: [buybackProvider, pointsProvider, farmerPaymentsProvider],
      hero: (context, balance) => BalanceCard(
        balance: balance,
        onPay: () => unawaited(context.push(AppRoutes.farmerPay)),
      ),
      children: (context, balance) => [
        RowGroup(
          children: [
            LinkRow(
              icon: Icons.receipt_long_rounded,
              color: AppColors.chart3,
              title: l10n.ordersAndBills,
              onTap: () => unawaited(context.push(AppRoutes.farmerOrders)),
            ),
            LinkRow(
              icon: Icons.agriculture_rounded,
              color: AppColors.chart4,
              title: l10n.soldToShineGold,
              line: buyback != null && buyback.toCome > 0
                  ? l10n.amountToCome(rupees(buyback.toCome))
                  : null,
              onTap: () => unawaited(context.push(AppRoutes.farmerBuyback)),
            ),
            LinkRow(
              icon: Icons.stars_rounded,
              color: AppColors.chart2,
              title: l10n.pointsLabel,
              line: points == null ? null : l10n.pointsCount(points.balance),
              onTap: () => unawaited(context.push(AppRoutes.farmerPoints)),
            ),
          ],
        ),
        if (balance.billed > 0)
          ChartCard(
            title: l10n.paidOutOf(rupees(balance.paid), rupees(balance.billed)),
            child: ShareBar(
              parts: [
                ChartPart(
                  label: l10n.paidLabel,
                  value: balance.paid.toDouble(),
                  color: AppColors.chart1,
                  text: rupees(balance.paid),
                ),
                ChartPart(
                  label: l10n.beingChecked,
                  value: balance.checking.toDouble(),
                  color: AppColors.chart3,
                  text: rupees(balance.checking),
                ),
                ChartPart(
                  label: l10n.youNeedToPay,
                  value: balance.toPay.toDouble(),
                  color: AppColors.chart2,
                  text: rupees(balance.toPay),
                ),
              ],
            ),
          ),
        const _Months(),
        SectionHeader(title: l10n.passbook),
        const _Passbook(),
      ],
    );
  }
}

/// What went out and what came in, over the last six months.
class _Months extends ConsumerWidget {
  const _Months();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final months = TrendSpan.months.starts(DateTime.now());
    final paid = List<double>.filled(months.length, 0);
    final got = List<double>.filled(months.length, 0);
    void add(List<double> to, DateTime at, int paise) {
      final day = at.toLocal();
      final i =
          months.indexWhere((m) => m.year == day.year && m.month == day.month);
      if (i >= 0) to[i] += paise;
    }

    for (final payment
        in ref.watch(farmerPaymentsProvider).data ?? const <FarmerPayment>[]) {
      if (payment.status == PaymentStatus.paid) {
        add(paid, payment.at, payment.amount);
      }
    }
    for (final payout in ref.watch(buybackProvider).data?.payouts ??
        const <BuybackPayout>[]) {
      add(got, payout.paidAt, payout.amount);
    }
    if ([...paid, ...got].every((n) => n == 0)) return const SizedBox.shrink();
    final month =
        DateFormat.MMM(Localizations.localeOf(context).toLanguageTag());
    return ChartCard(
      title: l10n.moneyEachMonth,
      child: ColumnChart(
        labels: [for (final m in months) month.format(m)],
        series: [paid, got],
        names: [l10n.youPaid, l10n.shineGoldPaidYou],
        colors: const [AppColors.chart3, AppColors.chart1],
        write: (paise) => rupeesShort(paise.round()),
      ),
    );
  }
}

/// Money that moved, either way, newest first, month by month.
class _Passbook extends ConsumerWidget {
  const _Passbook();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final saved = ref.watch(farmerPaymentsProvider);
    final payments = saved.data;
    if (saved.isFirstLoad) {
      return const ShineShimmer(child: RowsSkeleton(count: 3));
    }
    if (payments == null) {
      return ShineEmptyState.error(
        context: context,
        message: formatApiError(saved.error ?? ''),
        onRetry: ref.read(farmerPaymentsProvider.notifier).refresh,
      );
    }
    final payouts = ref.watch(buybackProvider).data?.payouts ?? const [];
    final entries = <(DateTime, Widget)>[
      for (final payment in payments) (payment.at, _paidRow(context, payment)),
      for (final payout in payouts)
        (
          payout.paidAt,
          MoneyRow(
            icon: Icons.south_west_rounded,
            title: l10n.shineGoldPaidYou,
            line: shortDay(context, payout.paidAt),
            amount: rupees(payout.amount),
            isIn: true,
          ),
        ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    if (entries.isEmpty) {
      return ShineEmptyState(
        icon: Icons.menu_book_rounded,
        title: l10n.noPassbook,
        subtitle: l10n.noPassbookHelp,
      );
    }

    final months = <DateTime, List<Widget>>{};
    for (final (at, row) in entries) {
      (months[DateTime(at.year, at.month)] ??= []).add(row);
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, month) in months.entries.indexed) ...[
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              i == 0 ? 0 : AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Text(
              DateFormat.yMMMM(locale).format(month.key),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          RowGroup(children: month.value),
        ],
      ],
    );
  }

  Widget _paidRow(BuildContext context, FarmerPayment payment) {
    final l10n = context.l10n;
    final how = switch (payment.method) {
      PaymentMethod.online => l10n.paidOnline,
      PaymentMethod.bankDeposit => l10n.paidAtBank,
      PaymentMethod.upi => 'UPI',
      PaymentMethod.other => null,
    };
    return MoneyRow(
      color: AppColors.chart5,
      icon: Icons.north_east_rounded,
      title: l10n.youPaid,
      line: [
        shortDay(context, payment.at),
        if (how != null) how,
      ].join(' · '),
      amount: rupees(payment.amount),
      tag: switch (payment.status) {
        PaymentStatus.underReview => ShineTag(
            label: l10n.beingChecked,
            tone: ShineTone.waiting,
            icon: Icons.schedule_rounded,
          ),
        PaymentStatus.failed => ShineTag(
            label: l10n.notReceived,
            tone: ShineTone.problem,
            icon: Icons.error_rounded,
          ),
        _ => null,
      },
      onTap: () => unawaited(context.push(AppRoutes.farmerPayment(payment.id))),
    );
  }
}
