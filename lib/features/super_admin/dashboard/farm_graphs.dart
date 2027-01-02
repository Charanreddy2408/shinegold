import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/enum_l10n.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/charts.dart';

/// Two columns on a laptop, each as long as it needs. One column on a phone,
/// where left and right take turns.
class TwoColumns extends StatelessWidget {
  const TwoColumns({super.key, required this.left, required this.right});

  final List<Widget> left;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => box.maxWidth < 760
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0;
                      i < math.max(left.length, right.length);
                      i++) ...[
                    if (i < left.length) left[i],
                    if (i < right.length) right[i],
                  ],
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final column in [left, right])
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: column,
                      ),
                    ),
                ],
              ),
      );
}

/// How all farms stand today.
class FarmStatusCard extends StatelessWidget {
  const FarmStatusCard(this.farms, this.onOpen, {super.key});

  final List<Farm> farms;
  final ValueChanged<QuickFarmFilter> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ChartPart part(
      FarmVisitStatus status,
      String label,
      Color color, [
      QuickFarmFilter? filter,
    ]) =>
        ChartPart(
          label: label,
          value: farms.where((f) => f.status == status).length.toDouble(),
          color: color,
          onTap: filter == null ? null : () => onOpen(filter),
        );
    return ChartCard(
      title: l10n.farmsRightNow,
      child: DonutChart(
        total: '${farms.length}',
        totalLabel: l10n.navFarms,
        parts: [
          part(FarmVisitStatus.visited, l10n.completedLabel, AppColors.chart1),
          part(FarmVisitStatus.pending, l10n.pending, AppColors.chart2),
          part(FarmVisitStatus.ongoing, l10n.ongoingLabel, AppColors.chart3),
          part(FarmVisitStatus.blocked, l10n.blockedLabel, AppColors.chart4),
          part(
            FarmVisitStatus.harvested,
            l10n.harvestedLabel,
            AppColors.chart5,
            QuickFarmFilter.completed,
          ),
        ],
      ),
    );
  }
}

/// How many farms are ready in each of the next six months.
class HarvestsAheadCard extends StatelessWidget {
  const HarvestsAheadCard(this.farms, this.onOpen, {super.key});

  static const _months = 6;

  final List<Farm> farms;

  /// Gets the month of the column that was tapped.
  final ValueChanged<DateTime> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateUtils.dateOnly(DateTime.now());
    final months = [
      for (var i = 0; i < _months; i++) DateTime(now.year, now.month + i),
    ];
    final locale = Localizations.localeOf(context).toLanguageTag();
    final ahead = [
      for (final farm in farms)
        if (farm.hasHarvestDate &&
            farm.status != FarmVisitStatus.harvested &&
            !farm.harvestDate.toLocal().isBefore(now))
          farm.harvestDate.toLocal(),
    ];
    final last = DateTime(now.year, now.month + _months);
    if (!ahead.any((d) => d.isBefore(last))) return const SizedBox.shrink();
    return ChartCard(
      title: l10n.harvestsAhead,
      subtitle: l10n.monthsCount(_months),
      child: ColumnChart(
        colors: const [AppColors.chart2],
        labels: [for (final m in months) DateFormat.MMM(locale).format(m)],
        series: [
          [
            for (final m in months)
              ahead
                  .where((d) => d.year == m.year && d.month == m.month)
                  .length
                  .toDouble(),
          ],
        ],
        onTap: (i) => onOpen(months[i]),
      ),
    );
  }
}

/// Which crops take the land, biggest first. Small ones are added up.
class CropLandCard extends StatelessWidget {
  const CropLandCard(this.farms, {super.key});

  static const _shown = 5;

  final List<Farm> farms;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final land = <String, (String, double)>{};
    for (final farm in farms) {
      final crop = farm.crop.trim();
      if (crop.isEmpty || farm.totalAcres <= 0) continue;
      final before = land[crop.toLowerCase()];
      land[crop.toLowerCase()] =
          (before?.$1 ?? crop, (before?.$2 ?? 0) + farm.totalAcres);
    }
    if (land.isEmpty) return const SizedBox.shrink();
    final crops = land.values.toList()..sort((a, b) => b.$2.compareTo(a.$2));
    final rest = crops.skip(_shown).fold<double>(0, (sum, c) => sum + c.$2);
    ChartPart part(String label, double acres, Color color) => ChartPart(
          label: label,
          value: acres,
          color: color,
          text: l10n.acresLabel(formatAcres(acres)),
        );
    return ChartCard(
      title: l10n.landByCrop,
      child: RankBars(
        parts: [
          for (final (crop, acres) in crops.take(_shown))
            part(crop, acres, AppColors.chart1),
          if (rest > 0) part(l10n.other, rest, AppColors.chartOther),
        ],
      ),
    );
  }
}

/// What the last visits said about the plants. A farm nobody has reported on is
/// counted as that, never as healthy. Left out until there is a first report.
class FarmHealthCard extends StatelessWidget {
  const FarmHealthCard(this.farms, {super.key});

  final List<Farm> farms;

  @override
  Widget build(BuildContext context) {
    if (farms.every((f) => f.healthStatus == null)) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    ChartPart part(FarmHealthStatus? health, String label, Color color) =>
        ChartPart(
          label: label,
          value: farms.where((f) => f.healthStatus == health).length.toDouble(),
          color: color,
        );
    return ChartCard(
      title: l10n.farmHealthNow,
      child: ShareBar(
        parts: [
          for (final (health, color) in const [
            (FarmHealthStatus.healthy, AppColors.chart1),
            (FarmHealthStatus.needsWater, AppColors.chart5),
            (FarmHealthStatus.needsAttention, AppColors.chart2),
            (FarmHealthStatus.urgentVisit, AppColors.chart4),
            (FarmHealthStatus.critical, AppColors.error),
          ])
            part(health, health.localized(l10n), color),
          part(null, l10n.notReported, AppColors.chartOther),
        ],
      ),
    );
  }
}
