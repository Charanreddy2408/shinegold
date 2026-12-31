import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/charts.dart';

/// What was bought, counted from the slips themselves: week by week, by grade
/// and by crop. A graph with nothing to show is left out.
class BuyingGraphs extends StatelessWidget {
  const BuyingGraphs({super.key, required this.pickups});

  final List<Pickup> pickups;

  static const _margin = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.lg,
    AppSpacing.lg,
    0,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bought = [
      for (final p in pickups)
        if (p.weighing != null && p.stage != PickupStage.cancelled) p,
    ];
    if (bought.isEmpty) return const SizedBox.shrink();

    final weeks = TrendSpan.weeks.starts(DateTime.now()).skip(2).toList();
    final kgs = List<double>.filled(weeks.length, 0);
    final grades = <CropGrade, double>{};
    final crops = <String, double>{};
    for (final p in bought) {
      final w = p.weighing!;
      final week = weeks.lastIndexWhere((start) => !w.at.isBefore(start));
      if (week >= 0) kgs[week] += w.netKg;
      grades[w.grade] = (grades[w.grade] ?? 0) + w.netKg;
      crops[p.crop] = (crops[p.crop] ?? 0) + w.netKg;
    }
    final day =
        DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag());
    const colors = [
      AppColors.chart1,
      AppColors.chart2,
      AppColors.chart3,
      AppColors.chart4,
      AppColors.chart5,
    ];
    final ranked = crops.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    String whole(double kg) => kilos(kg.roundToDouble());

    return Column(
      children: [
        if (kgs.any((kg) => kg > 0))
          ChartCard(
            title: l10n.boughtEachWeek,
            margin: _margin,
            child: ColumnChart(
              labels: [for (final week in weeks) day.format(week)],
              series: [kgs],
              write: whole,
            ),
          ),
        if (grades.length > 1)
          ChartCard(
            title: l10n.byGrade,
            margin: _margin,
            child: ShareBar(
              parts: [
                for (final (i, grade) in CropGrade.values.indexed)
                  ChartPart(
                    label: l10n.gradeName(grade.letter),
                    value: grades[grade] ?? 0,
                    color: const [
                      AppColors.chart1,
                      AppColors.chart2,
                      AppColors.chart4,
                    ][i],
                    text: whole(grades[grade] ?? 0),
                  ),
              ],
            ),
          ),
        if (ranked.length > 1)
          ChartCard(
            title: l10n.byCrop,
            margin: _margin,
            child: RankBars(
              parts: [
                for (final (i, crop) in ranked.take(5).indexed)
                  ChartPart(
                    label: crop.key,
                    value: crop.value,
                    color: colors[i],
                    text: whole(crop.value),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
