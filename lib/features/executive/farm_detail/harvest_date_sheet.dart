import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/drafts.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_sheet.dart';

typedef HarvestChange = ({DateTime date, String? reason});

/// Asks for a new harvest date. Returns null when nothing was chosen.
Future<HarvestChange?> showHarvestDateSheet(BuildContext context, Farm farm) =>
    showShineSheetBody<HarvestChange>(
      context: context,
      builder: (_) => _HarvestDateSheet(farm: farm),
    );

class _HarvestDateSheet extends StatefulWidget {
  const _HarvestDateSheet({required this.farm});

  final Farm farm;

  @override
  State<_HarvestDateSheet> createState() => _HarvestDateSheetState();
}

class _HarvestDateSheetState extends State<_HarvestDateSheet> {
  late final _draftKey = 'harvest-reason-${widget.farm.id}';
  late final _reason = Drafts.controller(_draftKey);
  late DateTime _date =
      widget.farm.hasHarvestDate ? widget.farm.harvestDate : DateTime.now();
  bool _sameDay = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final now = DateTime.now();
    final first = DateTime(2020);
    final last = now.add(const Duration(days: 365 * 3));
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(first)
          ? first
          : _date.isAfter(last)
              ? last
              : _date,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = picked;
      _sameDay = false;
    });
  }

  void _save() {
    final farm = widget.farm;
    if (farm.hasHarvestDate && DateUtils.isSameDay(_date, farm.harvestDate)) {
      setState(() => _sameDay = true);
      return;
    }
    final reason = _reason.text.trim();
    Drafts.discard(_draftKey);
    Navigator.pop(context, (date: _date, reason: reason.isEmpty ? null : reason));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final farm = widget.farm;
    return ShineSheetBody(
      title: l10n.updateHarvestDate,
      subtitle: farm.hasHarvestDate
          ? l10n.currentHarvestDate(shortDay(context, farm.harvestDate))
          : l10n.currentNotSet,
      footer: ShinePrimaryButton(label: l10n.saveHarvestDate, onPressed: _save),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            minTileHeight: 64,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded, color: AppColors.leaf),
            title: Text(
              shortDay(context, _date),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: Text(
              _sameDay ? l10n.pickDifferentDateToSave : l10n.tapToPickNewDate,
              style: _sameDay ? const TextStyle(color: AppColors.error) : null,
            ),
            onTap: _pick,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _reason,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            decoration: InputDecoration(
              labelText: l10n.reasonOptional,
              hintText: l10n.whyHarvestDateChanging,
            ),
          ),
        ],
      ),
    );
  }
}
