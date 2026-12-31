import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../data/models/harvest_date_change.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/enum_l10n.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/shine_card.dart';

/// When the farm is harvested, how that date moved, and the way to move it.
class HarvestCard extends StatefulWidget {
  const HarvestCard({
    super.key,
    required this.farm,
    required this.history,
    required this.canEdit,
    required this.onEdit,
  });

  final Farm farm;
  final List<HarvestDateChange> history;
  final bool canEdit;

  /// Null while the farm is still arriving.
  final VoidCallback? onEdit;

  @override
  State<HarvestCard> createState() => _HarvestCardState();
}

class _HarvestCardState extends State<HarvestCard> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final farm = widget.farm;
    final history = widget.history;
    final kind = [
      harvestTypeText(l10n, farm.harvestType),
      if (farm.harvestStatus != HarvestStatus.upcoming)
        farm.harvestStatus.localized(l10n),
    ].where((s) => s.isNotEmpty).join(' · ');
    final edit = widget.canEdit
        ? TextButton(
            onPressed: widget.onEdit,
            child: Text(farm.hasHarvestDate ? l10n.change : l10n.setHarvestDate),
          )
        : null;
    final below = edit != null && isCramped(context);

    return ShineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      farm.hasHarvestDate
                          ? shortDay(context, farm.harvestDate)
                          : l10n.notSet,
                      style: text.titleLarge,
                    ),
                    if (farm.hasHarvestDate &&
                        farm.harvestStatus != HarvestStatus.completed)
                      Text(
                        harvestCountdown(context, farm.harvestDate),
                        style: text.bodyMedium,
                      ),
                    if (kind.isNotEmpty) Text(kind, style: text.bodyMedium),
                  ],
                ),
              ),
              if (!below && edit != null) edit,
            ],
          ),
          if (below) Align(alignment: Alignment.centerRight, child: edit),
          for (final change in _all ? history : history.take(1)) ...[
            const Divider(height: AppSpacing.xxl),
            _Change(change: change),
          ],
          if (!_all && history.length > 1)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => setState(() => _all = true),
                child: Text(l10n.showAllCount(history.length)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Change extends StatelessWidget {
  const _Change({required this.change});

  final HarvestDateChange change;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hadDate =
        change.oldDate.toUtc().year > Farm.unsetHarvestDate.year;
    final reason = change.reason?.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [
            if (hadDate) shortDay(context, change.oldDate),
            shortDay(context, change.newDate),
          ].map((d) => d.replaceAll(' ', '\u00A0')).join(' → '),
          style: text.labelLarge?.copyWith(color: AppColors.ink),
        ),
        if (reason.isNotEmpty) Text(reason, style: text.bodyMedium),
        Text(
          [
            change.changedByName.trim(),
            shortDay(context, change.changedAt),
          ].where((s) => s.isNotEmpty).join(' · '),
          style: text.labelMedium?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
