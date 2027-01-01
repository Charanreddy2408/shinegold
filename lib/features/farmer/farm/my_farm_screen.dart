import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/link_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/saved_page.dart';
import 'farm_land_card.dart';
import 'report_row.dart';

/// The land, what its soil and water tests said, and photos and videos.
class MyFarmScreen extends ConsumerWidget {
  const MyFarmScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return SavedPage<FarmerAccount>(
      isTab: true,
      title: l10n.navMyFarm,
      main: farmerAccountProvider,
      also: [farmReportsProvider],
      children: (context, account) => [
        const SizedBox(height: AppSpacing.sm),
        if (account.farms.isEmpty)
          ShineEmptyState(
            icon: Icons.eco_rounded,
            title: l10n.noFarmHere,
            subtitle: l10n.noFarmHereHelp,
          ),
        for (final (i, farm) in account.farms.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          FarmLandCard(farm: farm, large: true),
        ],
        SectionHeader(title: l10n.soilAndWaterReports),
        _Reports(withFarm: account.farms.length > 1),
        const SizedBox(height: AppSpacing.xxl),
        RowGroup(
          children: [
            LinkRow(
              icon: Icons.play_circle_outline_rounded,
              title: l10n.photosAndVideos,
              line: l10n.photosAndVideosHelp,
              onTap: () => unawaited(context.push(AppRoutes.farmerMedia)),
            ),
          ],
        ),
      ],
    );
  }
}

class _Reports extends ConsumerWidget {
  const _Reports({required this.withFarm});

  final bool withFarm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final saved = ref.watch(farmReportsProvider);
    final reports = saved.data;
    if (saved.isFirstLoad) {
      return const ShineShimmer(child: RowsSkeleton(count: 2));
    }
    if (reports == null) {
      return ShineEmptyState.error(
        context: context,
        message: formatApiError(saved.error ?? ''),
        onRetry: ref.read(farmReportsProvider.notifier).refresh,
      );
    }
    if (reports.isEmpty) {
      return ShineEmptyState(
        icon: Icons.science_rounded,
        title: l10n.noReports,
        subtitle: l10n.noReportsHelp,
      );
    }
    return RowGroup(
      children: [
        for (final report in reports)
          ReportRow(report: report, withFarm: withFarm),
      ],
    );
  }
}
