import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/enum_l10n.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/aadhar_number_text.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/person_photo.dart';
import '../../../shared/widgets/shine_sheet.dart';

/// Everything about one farmer. Choosing a farm closes the sheet first, so
/// going back lands on the list.
Future<void> showFarmerSheet(BuildContext context, Farmer farmer) async {
  final farmId = await showShineSheetBody<String>(
    context: context,
    builder: (_) => _FarmerSheet(farmer: farmer),
  );
  if (farmId == null || !context.mounted) return;
  unawaited(context.push(AppRoutes.farmDetail.replaceFirst(':id', farmId)));
}

class _FarmerSheet extends ConsumerStatefulWidget {
  const _FarmerSheet({required this.farmer});

  final Farmer farmer;

  @override
  ConsumerState<_FarmerSheet> createState() => _FarmerSheetState();
}

class _FarmerSheetState extends ConsumerState<_FarmerSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(farmerProvider(widget.farmer.id).notifier).ensure());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final brief = widget.farmer;
    final full = ref.watch(farmerProvider(brief.id)).data;
    final aadhar = full?.aadharNumber ?? brief.aadharNumber ?? '';
    final about = [
      if (full?.gender != null) full!.gender!.localized(l10n),
      if (full?.age != null) l10n.yearsOld(full!.age!),
    ].join(' · ');
    final farms = farmsOfFarmer(
      brief,
      ref.watch(farmsProvider).data ?? const [],
    );

    return ShineSheetBody(
      title: brief.name.trim().isEmpty ? brief.mobile : brief.name.trim(),
      subtitle: brief.mobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          Row(
            spacing: AppSpacing.lg,
            children: [
              PersonPhoto(
                name: brief.name,
                photoUrl: full?.photoUrl ?? brief.photoUrl,
                radius: 36,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Keeps its line, so nothing moves when it arrives.
                    Text(about, style: text.bodyLarge),
                    if (aadhar.isNotEmpty)
                      AadharNumberText(
                        number: aadhar,
                        style: text.bodyMedium,
                        labelBuilder: l10n.aadharLabel,
                      ),
                  ],
                ),
              ),
            ],
          ),
          FarmerContactActions(mobile: brief.mobile, farmerName: brief.name),
          if (farms.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.farms, style: text.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                RowGroup(
                  margin: EdgeInsets.zero,
                  children: [
                    for (final farm in farms)
                      FarmRow(
                        id: farm.id,
                        name: farm.name,
                        farm: farm,
                        line: farm.crop,
                        trailing: farm.totalAcres > 0
                            ? l10n.acresLabel(formatAcres(farm.totalAcres))
                            : '',
                        hero: false,
                        onTouch: () => preloadFarm(ref, farm.id),
                        onTap: () => Navigator.pop(context, farm.id),
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
