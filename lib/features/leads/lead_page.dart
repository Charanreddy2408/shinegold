import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../data/models/interaction.dart';
import '../../shared/utils/contact_launcher.dart';
import '../../shared/utils/date_text.dart';
import '../../shared/utils/enum_l10n.dart';
import '../../shared/utils/interaction_timeline_label.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/setting_row.dart';
import 'lead_people.dart';
import 'lead_words.dart';

/// A lead of somebody in the team, for an admin to read. Calling the farmer is
/// one tap away; changing it stays with the person who spoke to them.
class LeadPage extends ConsumerWidget {
  const LeadPage({super.key, required this.lead});

  final FarmerInteraction lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notes = lead.notes?.trim() ?? '';
    final place = lead.landLocation.trim();
    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          title: lead.farmerName,
          subtitle: [
            ref.watch(leadPeopleProvider).line(l10n, lead),
            shortDay(context, lead.createdAt),
          ].nonNulls.join(' · '),
          leading: const BackButton(),
        ),
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: AppSpacing.xxl,
            ),
            children: [
              if (lead.phoneNumber.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: FarmerContactActions(
                    mobile: lead.phoneNumber,
                    farmerName: lead.farmerName,
                  ),
                ),
              RowGroup(
                indent: SettingRow.indent,
                children: [
                  SettingRow(
                    icon: Icons.flag_rounded,
                    title: lead.status.localized(l10n),
                    value: interactionTimelineLabel(
                      context,
                      lead.plannedTimeline,
                    ),
                  ),
                  if (lead.phoneNumber.trim().isNotEmpty)
                    SettingRow(
                      icon: Icons.phone_rounded,
                      title: l10n.mobileNumber,
                      value: lead.phoneNumber,
                    ),
                  if (place.isNotEmpty)
                    SettingRow(
                      icon: Icons.place_rounded,
                      title: l10n.location,
                      value: place,
                    ),
                  SettingRow(
                    icon: Icons.landscape_rounded,
                    title: l10n.landStep,
                    value: leadLand(l10n, lead),
                  ),
                  if (notes.isNotEmpty)
                    SettingRow(
                      icon: Icons.notes_rounded,
                      title: l10n.notes,
                      value: notes,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
