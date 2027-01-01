import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/money_row.dart';
import '../../../core/theme/app_colors.dart';

IconData reportIcon(ReportKind kind) =>
    kind == ReportKind.water ? Icons.water_drop_rounded : Icons.layers_rounded;

String reportTitle(AppLocalizations l10n, ReportKind kind) =>
    kind == ReportKind.water ? l10n.waterReport : l10n.soilReport;

class ReportRow extends StatelessWidget {
  const ReportRow({super.key, required this.report, this.withFarm = false});

  final FarmReport report;

  /// Says which farm, for a farmer who has more than one.
  final bool withFarm;

  @override
  Widget build(BuildContext context) => MoneyRow(
        icon: reportIcon(report.kind),
        color: report.kind == ReportKind.water
            ? AppColors.chart6
            : AppColors.chart4,
        title: reportTitle(context.l10n, report.kind),
        line: [
          shortDay(context, report.takenOn),
          if (withFarm && report.farmName.isNotEmpty) report.farmName,
        ].join(' · '),
        onTap: () => unawaited(context.push(AppRoutes.farmerReport(report.id))),
      );
}
