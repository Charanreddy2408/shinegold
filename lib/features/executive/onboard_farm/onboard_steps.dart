import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/enums.dart';
import '../../../shared/utils/aadhar_format.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/enum_l10n.dart';
import '../../../shared/utils/geo_area.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/choice_row.dart';
import '../../../shared/widgets/farm_map_preview.dart';
import '../../../shared/widgets/farm_mark.dart';
import '../../../shared/widgets/photo_grid.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/step_form.dart';
import 'onboard_form.dart';

/// One of the three pages of the form: the land, the crop or the farmer.
class OnboardStep extends StatelessWidget {
  const OnboardStep({
    super.key,
    required this.step,
    required this.form,
    required this.keys,
    required this.focus,
    required this.errorOf,
    required this.onChanged,
    required this.onOpenMap,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    this.addressHelp,
    this.knownCrops = const [],
  });

  final int step;
  final OnboardForm form;
  final Map<FarmField, GlobalKey> keys;
  final Map<FarmField, FocusNode> focus;
  final String? Function(FarmField field) errorOf;

  /// Called after every change to [form].
  final VoidCallback onChanged;
  final VoidCallback onOpenMap;
  final VoidCallback onAddPhoto;
  final ValueChanged<int> onRemovePhoto;
  final String? addressHelp;

  /// Crops on this person's other farms, to tap instead of type.
  final List<String> knownCrops;

  static const _sides = EdgeInsets.symmetric(horizontal: AppSpacing.lg);

  @override
  Widget build(BuildContext context) => StepPage(
        children: [
          Padding(
            // Room on top for the first field's floating label.
            padding: _sides.copyWith(top: AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: switch (step) {
                0 => _land(context),
                1 => _crop(context),
                _ => _farmer(context),
              },
            ),
          ),
          if (step == 1) ...[
            SectionHeader(
              title: context.l10n.photosLabel,
              subtitle: context.l10n.optionalQuestion,
              trailing: Text(
                '${form.photos.length}/${OnboardForm.maxPhotos}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            PhotoGrid(
              photos: form.photos,
              max: OnboardForm.maxPhotos,
              onAdd: onAddPhoto,
              onRemove: onRemovePhoto,
            ),
          ],
        ],
      );

  List<Widget> _land(BuildContext context) {
    final l10n = context.l10n;
    return [
      _text(
        FarmField.name,
        l10n.farmNameInput,
        capitals: TextCapitalization.words,
      ),
      _LandCard(
        key: keys[FarmField.land],
        form: form,
        error: errorOf(FarmField.land),
        onOpenMap: onOpenMap,
      ),
      _text(
        FarmField.address,
        l10n.locationAddressOptional,
        hint: l10n.locationAddressHint,
        help: addressHelp,
        capitals: TextCapitalization.words,
        lines: 3,
        action: TextInputAction.done,
      ),
    ];
  }

  List<Widget> _crop(BuildContext context) {
    final l10n = context.l10n;
    final numbers = [
      _text(
        FarmField.acres,
        l10n.totalAcresInput,
        keyboard: const TextInputType.numberWithOptions(decimal: true),
        formatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d{0,4}\.?\d{0,2}')),
        ],
      ),
      _text(
        FarmField.plants,
        l10n.numberOfPlantsInput,
        keyboard: TextInputType.number,
        formatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(7),
        ],
        action: TextInputAction.done,
      ),
    ];
    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          _text(
            FarmField.crop,
            l10n.cropInput,
            capitals: TextCapitalization.words,
          ),
          if (knownCrops.isNotEmpty)
            _choices(
              knownCrops,
              selected: form.of(FarmField.crop),
              label: (crop) => crop,
              onSelected: (crop) => form.text[FarmField.crop]!.text = crop,
            ),
        ],
      ),
      _group(
        context,
        FarmField.harvestType,
        l10n.harvestTypeInput,
        _choices(
          HarvestType.values,
          selected: form.harvestType,
          label: (type) => type.localized(l10n),
          onSelected: (type) => form.harvestType = type,
        ),
      ),
      _date(context),
      if (isCramped(context))
        ...numbers
      else
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: [for (final field in numbers) Expanded(child: field)],
        ),
    ];
  }

  List<Widget> _farmer(BuildContext context) {
    final l10n = context.l10n;
    return [
      _text(
        FarmField.farmer,
        l10n.farmerName,
        capitals: TextCapitalization.words,
      ),
      _text(
        FarmField.mobile,
        l10n.mobileNumber,
        keyboard: TextInputType.phone,
        formatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[\d+ ]')),
          LengthLimitingTextInputFormatter(16),
        ],
      ),
      _text(
        FarmField.aadhaar,
        l10n.aadharNumberInput,
        keyboard: TextInputType.number,
        formatters: [AadharInputFormatter()],
      ),
      _text(
        FarmField.age,
        l10n.age,
        keyboard: TextInputType.number,
        formatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        action: TextInputAction.done,
      ),
      _group(
        context,
        FarmField.gender,
        l10n.gender,
        _choices(
          Gender.values,
          selected: form.gender,
          label: (gender) => gender.localized(l10n),
          onSelected: (gender) => form.gender = gender,
        ),
      ),
    ];
  }

  Widget _text(
    FarmField field,
    String label, {
    String? hint,
    String? help,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    TextCapitalization capitals = TextCapitalization.none,
    TextInputAction action = TextInputAction.next,
    int lines = 1,
  }) =>
      TextField(
        key: keys[field],
        controller: form.text[field],
        focusNode: focus[field],
        keyboardType: keyboard ?? TextInputType.text,
        inputFormatters: formatters,
        textCapitalization: capitals,
        textInputAction: action,
        minLines: 1,
        maxLines: lines,
        // These are the farmer's details, not the phone owner's.
        autofillHints: null,
        onChanged: (_) => onChanged(),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: help,
          errorText: errorOf(field),
        ),
      );

  /// A question answered by choosing, with its name above and its problem below.
  Widget _group(
    BuildContext context,
    FarmField field,
    String label,
    Widget child,
  ) {
    final text = Theme.of(context).textTheme;
    final error = errorOf(field);
    return Semantics(
      key: keys[field],
      container: true,
      explicitChildNodes: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          ExcludeSemantics(child: Text(label, style: text.titleSmall)),
          child,
          if (error != null)
            Text(
              error,
              style: text.bodySmall?.copyWith(color: AppColors.error),
            ),
        ],
      ),
    );
  }

  Widget _choices<T>(
    List<T> values, {
    required T? selected,
    required String Function(T value) label,
    required ValueChanged<T> onSelected,
  }) =>
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final value in values)
            ShineChoice(
              label: label(value),
              selected: value == selected,
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
                onSelected(value);
                onChanged();
              },
            ),
        ],
      );

  Widget _date(BuildContext context) {
    final l10n = context.l10n;
    final date = form.harvestDate;
    final shape = AppTheme.shape(AppSpacing.radiusMd);
    return Semantics(
      key: keys[FarmField.harvestDate],
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: shape,
          onTap: () async {
            FocusManager.instance.primaryFocus?.unfocus();
            final today = DateUtils.dateOnly(DateTime.now());
            final picked = await showDatePicker(
              context: context,
              initialDate: date ?? today,
              firstDate: today,
              lastDate: today.add(const Duration(days: 365 * 3)),
            );
            if (picked == null) return;
            form.harvestDate = picked;
            onChanged();
          },
          child: InputDecorator(
            isEmpty: date == null,
            decoration: InputDecoration(
              labelText: l10n.harvestDateInput,
              errorText: errorOf(FarmField.harvestDate),
              suffixIcon: const Icon(Icons.event_rounded, color: AppColors.leaf),
            ),
            child: date == null ? null : Text(shortDay(context, date)),
          ),
        ),
      ),
    );
  }
}

/// The land on its map, or the way to mark it.
class _LandCard extends StatelessWidget {
  const _LandCard({
    super.key,
    required this.form,
    required this.error,
    required this.onOpenMap,
  });

  final OnboardForm form;
  final String? error;
  final VoidCallback onOpenMap;

  /// A made-up plot that shows what marking the corners gives.
  static const _example = [
    (0.0, 0.0),
    (0.9, 0.25),
    (0.75, 1.3),
    (0.1, 1.5),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final land = form.land;
    final center = land.isEmpty ? null : GeoArea.centroid(land);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (center != null) ...[
          FarmMapPreview(
            // Fits itself to the land once, when it is first drawn.
            key: ValueKey(Object.hashAll(land)),
            latitude: center.latitude,
            longitude: center.longitude,
            boundary: [for (final c in land) (c.latitude, c.longitude)],
            label: l10n.editFarmBoundary,
            onTap: onOpenMap,
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.cornersMarked(land.length),
                  style: text.titleSmall,
                ),
              ),
              TextButton(onPressed: onOpenMap, child: Text(l10n.change)),
            ],
          ),
        ] else
          DecoratedBox(
            decoration: ShapeDecoration(
              color: AppColors.leafSoft,
              shape: AppTheme.shape(
                AppSpacing.radiusLg,
                side: error == null
                    ? BorderSide.none
                    : const BorderSide(color: AppColors.error),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                spacing: AppSpacing.md,
                children: [
                  const SizedBox(
                    height: 88,
                    width: 144,
                    child: CustomPaint(painter: LandShapePainter(_example)),
                  ),
                  ShineSecondaryButton(
                    label: l10n.markFarmBoundaryOnMap,
                    icon: Icons.add_location_alt_rounded,
                    onPressed: onOpenMap,
                  ),
                ],
              ),
            ),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              error!,
              style: text.bodySmall?.copyWith(color: AppColors.error),
            ),
          ),
      ],
    );
  }
}
