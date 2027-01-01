import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/store.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/charts.dart';

const _colors = [
  AppColors.chart1,
  AppColors.chart2,
  AppColors.chart3,
  AppColors.chart4,
  AppColors.chart5,
];

/// Money week by week, for orders and for payments.
class WeeklyMoney extends StatelessWidget {
  const WeeklyMoney({super.key, required this.title, required this.money});

  final String title;

  /// When, and how much in paise.
  final Iterable<(DateTime, int)> money;

  static const margin = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.lg,
    AppSpacing.lg,
    0,
  );

  @override
  Widget build(BuildContext context) {
    final weeks = TrendSpan.weeks.starts(DateTime.now()).skip(2).toList();
    final sums = List<double>.filled(weeks.length, 0);
    for (final (at, paise) in money) {
      final week = weeks.lastIndexWhere((start) => !at.isBefore(start));
      if (week >= 0) sums[week] += paise;
    }
    if (sums.every((sum) => sum == 0)) return const SizedBox.shrink();
    final day =
        DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag());
    return ChartCard(
      title: title,
      margin: margin,
      child: ColumnChart(
        labels: [for (final week in weeks) day.format(week)],
        series: [sums],
        write: (paise) => rupeesShort(paise.round()),
      ),
    );
  }
}

/// What was sold, counted from the orders themselves. A graph with nothing to
/// show is left out.
class SellingGraphs extends StatelessWidget {
  const SellingGraphs({super.key, required this.orders});

  final List<StaffOrder> orders;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sold = [
      for (final order in orders)
        if (!order.cancelled) order.bill,
    ];
    final byProduct = <String, int>{};
    for (final item in sold.expand((bill) => bill.items)) {
      byProduct[item.name] = (byProduct[item.name] ?? 0) + item.total;
    }
    final ranked = byProduct.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      children: [
        WeeklyMoney(
          title: l10n.soldEachWeek,
          money: [for (final bill in sold) (bill.placedAt, bill.total)],
        ),
        if (ranked.length > 1)
          ChartCard(
            title: l10n.mostSold,
            margin: WeeklyMoney.margin,
            child: RankBars(
              parts: [
                for (final (i, product) in ranked.take(5).indexed)
                  ChartPart(
                    label: product.key,
                    value: product.value.toDouble(),
                    color: _colors[i],
                    text: rupeesShort(product.value),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
