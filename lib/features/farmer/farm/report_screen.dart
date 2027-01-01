import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/open_link.dart';
import '../../../shared/widgets/photo_gallery.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_image.dart';
import '../../../shared/widgets/saved_page.dart';
import 'report_row.dart';

/// One soil or water test: what it means first, then the paper itself.
class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.id});

  final String id;

  FarmReport? _find(List<FarmReport> reports) =>
      reports.where((r) => r.id == id).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return SavedPage<List<FarmReport>>(
      title: l10n.soilAndWaterReports,
      main: farmReportsProvider,
      empty: (context, reports) => _find(reports) == null
          ? ShineEmptyState(
              icon: Icons.science_rounded,
              title: l10n.notHereAnyMore,
            )
          : null,
      children: (context, reports) {
        final report = _find(reports)!;
        final photos = [
          for (final file in report.files)
            if (!file.isPdf) file.url,
        ];
        return [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(reportTitle(l10n, report.kind), style: text.headlineSmall),
                Text(
                  [
                    shortDay(context, report.takenOn),
                    if (report.farmName.isNotEmpty) report.farmName,
                  ].join(' · '),
                  style: text.bodyLarge,
                ),
                if (report.note != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  ShineCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.xs,
                      children: [
                        Text(l10n.whatItMeans, style: text.titleMedium),
                        Text(report.note!, style: text.bodyLarge),
                      ],
                    ),
                  ),
                ],
                for (final (i, url) in photos.indexed) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Semantics(
                    button: true,
                    child: GestureDetector(
                      onTap: () => showPhotoGallery(context,
                          urls: photos, initialIndex: i),
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: ShineImage(
                          url: url,
                          radius: AppSpacing.radiusLg,
                          semanticLabel: l10n.photoNumber(i + 1, photos.length),
                        ),
                      ),
                    ),
                  ),
                ],
                for (final file in report.files)
                  if (file.isPdf) ...[
                    const SizedBox(height: AppSpacing.lg),
                    ShineSecondaryButton(
                      icon: Icons.description_rounded,
                      label: l10n.openReport,
                      onPressed: () => openLink(context, file.url),
                    ),
                  ],
              ],
            ),
          ),
        ];
      },
    );
  }
}
