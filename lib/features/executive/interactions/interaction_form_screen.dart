import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/utils/enum_l10n.dart';
import '../../../core/network/action_key.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/interaction.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/utils/interaction_timeline_label.dart';
import '../../../shared/utils/l10n_ext.dart';

const _cropOptions = <String>[
  'Cotton',
  'Paddy',
  'Wheat',
  'Maize',
  'Groundnut',
  'Sugarcane',
  'Chilli',
  'Turmeric',
  'Vegetables',
  'Millets',
  'Other',
];

/// Crop values are stored and sent to the API in English; only the label the
/// executive reads is translated.
String _cropLabel(BuildContext context, String crop) {
  switch (crop) {
    case 'Cotton':
      return context.l10n.cropCotton;
    case 'Paddy':
      return context.l10n.cropPaddy;
    case 'Wheat':
      return context.l10n.cropWheat;
    case 'Maize':
      return context.l10n.cropMaize;
    case 'Groundnut':
      return context.l10n.cropGroundnut;
    case 'Sugarcane':
      return context.l10n.cropSugarcane;
    case 'Chilli':
      return context.l10n.cropChilli;
    case 'Turmeric':
      return context.l10n.cropTurmeric;
    case 'Vegetables':
      return context.l10n.cropVegetables;
    case 'Millets':
      return context.l10n.cropMillets;
    default:
      return context.l10n.other;
  }
}

class InteractionFormScreen extends ConsumerStatefulWidget {
  const InteractionFormScreen({super.key, this.existing});

  final FarmerInteraction? existing;

  @override
  ConsumerState<InteractionFormScreen> createState() =>
      _InteractionFormScreenState();
}

class _InteractionFormScreenState extends ConsumerState<InteractionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _location;
  late final TextEditingController _acres;
  late final TextEditingController _notes;
  late final TextEditingController _otherCrop;

  String? _crop;
  late InteractionTimeline _plannedTimeline;
  InteractionStatus _status = InteractionStatus.uncertain;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.farmerName ?? '');
    _phone = TextEditingController(text: e?.phoneNumber ?? '');
    _location = TextEditingController(text: e?.landLocation ?? '');
    _acres = TextEditingController(
      text: e == null ? '' : e.acres.toString().replaceAll(RegExp(r'\.0$'), ''),
    );
    _notes = TextEditingController(text: e?.notes ?? '');
    _otherCrop = TextEditingController();
    _plannedTimeline = e?.plannedTimeline ?? InteractionTimeline.fourWeeks;
    if (e != null) {
      _status = e.status;
      if (_cropOptions.contains(e.currentCrop)) {
        _crop = e.currentCrop;
      } else {
        _crop = 'Other';
        _otherCrop.text = e.currentCrop;
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _location.dispose();
    _acres.dispose();
    _notes.dispose();
    _otherCrop.dispose();
    super.dispose();
  }

  String get _resolvedCrop {
    if (_crop == 'Other') return _otherCrop.text.trim();
    return _crop?.trim() ?? '';
  }

  final _actionKey = newActionKey();

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_crop == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.selectACrop)),
      );
      return;
    }
    if (_crop == 'Other' && _otherCrop.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.enterTheCropName)),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final repo = ref.read(interactionRepositoryProvider);
      if (_isEdit) {
        await repo.update(
          widget.existing!.id,
          UpdateInteractionRequest(
            farmerName: _name.text.trim(),
            phoneNumber: _phone.text.trim(),
            landLocation: _location.text.trim(),
            acres: double.parse(_acres.text.trim()),
            currentCrop: _resolvedCrop,
            plannedTimeline: _plannedTimeline,
            status: _status,
            notes: _notes.text.trim().isEmpty ? '' : _notes.text.trim(),
          ),
        );
      } else {
        await repo.create(
          CreateInteractionRequest(
            farmerName: _name.text.trim(),
            phoneNumber: _phone.text.trim(),
            landLocation: _location.text.trim(),
            acres: double.parse(_acres.text.trim()),
            currentCrop: _resolvedCrop,
            plannedTimeline: _plannedTimeline,
            status: _status,
            notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          ),
          actionKey: _actionKey,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? context.l10n.interactionUpdated
                : context.l10n.interactionSaved,
          ),
          backgroundColor: AppColors.secondary,
        ),
      );
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(formatApiError(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvasDeep,
      body: AppBackground(
        header: PageHeader(
          title: _isEdit
              ? context.l10n.editInteractionTitle
              : context.l10n.recordInteractionButton,
          subtitle: context.l10n.captureProspectFarmerDetails,
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(labelText: context.l10n.farmerName),
                validator: (v) =>
                    (v == null || v.trim().isEmpty)
                        ? context.l10n.requiredField
                        : null,
              ),
              SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                  LengthLimitingTextInputFormatter(15),
                ],
                decoration: InputDecoration(labelText: context.l10n.farmerPhone),
                validator: (v) {
                  if (v == null || v.trim().length < 7) {
                    return context.l10n.enterValidPhoneNumber;
                  }
                  return null;
                },
              ),
              SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _location,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: context.l10n.landLocationInput,
                  hintText: context.l10n.landLocationHint,
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty)
                        ? context.l10n.requiredField
                        : null,
              ),
              SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _acres,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                decoration: InputDecoration(labelText: context.l10n.acres),
                validator: (v) {
                  final value = double.tryParse(v?.trim() ?? '');
                  if (value == null || value <= 0) {
                    return context.l10n.enterAcres;
                  }
                  return null;
                },
              ),
              SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                value: _crop,
                decoration: InputDecoration(labelText: context.l10n.currentCropInput),
                items: _cropOptions
                    .map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(_cropLabel(context, c)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _crop = v),
                validator: (v) => v == null ? context.l10n.selectACrop : null,
              ),
              if (_crop == 'Other') ...[
                SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _otherCrop,
                  decoration:
                      InputDecoration(labelText: context.l10n.specifyCrop),
                  validator: (v) {
                    if (_crop == 'Other' &&
                        (v == null || v.trim().isEmpty)) {
                      return context.l10n.requiredField;
                    }
                    return null;
                  },
                ),
              ],
              SizedBox(height: AppSpacing.md),
              _PlannedTimelinePicker(
                value: _plannedTimeline,
                onChanged: (timeline) =>
                    setState(() => _plannedTimeline = timeline),
              ),
              SizedBox(height: AppSpacing.lg),
              _OnboardingStatusPicker(
                value: _status,
                onChanged: (status) => setState(() => _status = status),
              ),
              SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _notes,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: context.l10n.notesOptionalInput,
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              ShinePrimaryButton(
                label: _isEdit
                    ? context.l10n.saveChanges
                    : context.l10n.saveInteraction,
                icon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: _saving ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fixed timeline buckets. A slider forced a false precision the farmer never
/// gave — these are the answers executives actually hear.
class _PlannedTimelinePicker extends StatelessWidget {
  const _PlannedTimelinePicker({
    required this.value,
    required this.onChanged,
  });

  final InteractionTimeline value;
  final ValueChanged<InteractionTimeline> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: AppColors.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.planningToTake,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            interactionTimelineLabel(context, value),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in interactionTimelineOptions)
                ChoiceChip(
                  label: Text(interactionTimelineLabel(context, option)),
                  selected: option == value,
                  onSelected: (_) => onChanged(option),
                  showCheckmark: false,
                  selectedColor: AppColors.primary.withValues(alpha: 0.18),
                  backgroundColor: AppColors.surfaceCard,
                  labelStyle: TextStyle(
                    color: option == value
                        ? AppColors.primaryDark
                        : AppColors.textSecondary,
                    fontWeight:
                        option == value ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                  ),
                  side: BorderSide(
                    color: option == value
                        ? AppColors.primary.withValues(alpha: 0.4)
                        : AppColors.borderSubtle,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OnboardingStatusPicker extends StatelessWidget {
  const _OnboardingStatusPicker({
    required this.value,
    required this.onChanged,
  });

  final InteractionStatus value;
  final ValueChanged<InteractionStatus> onChanged;

  IconData _icon(InteractionStatus status) {
    switch (status) {
      case InteractionStatus.readyToOnboard:
        return Icons.verified_rounded;
      case InteractionStatus.takingTime:
        return Icons.schedule_rounded;
      case InteractionStatus.uncertain:
        return Icons.help_outline_rounded;
    }
  }

  Color _color(InteractionStatus status) {
    switch (status) {
      case InteractionStatus.readyToOnboard:
        return AppColors.secondary;
      case InteractionStatus.takingTime:
        return AppColors.warning;
      case InteractionStatus.uncertain:
        return AppColors.textMuted;
    }
  }

  String _hint(BuildContext context, InteractionStatus status) {
    switch (status) {
      case InteractionStatus.readyToOnboard:
        return context.l10n.farmerReadyForOnboarding;
      case InteractionStatus.takingTime:
        return context.l10n.needsMoreTime;
      case InteractionStatus.uncertain:
        return context.l10n.stillEvaluating;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(context.l10n.onboardingStatusLabel,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        ...InteractionStatus.values.map((status) {
          final selected = value == status;
          final accent = _color(status);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onChanged(status),
                borderRadius: BorderRadius.circular(AppColors.cardRadius),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: selected
                        ? accent.withValues(alpha: 0.12)
                        : AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(AppColors.cardRadius),
                    border: Border.all(
                      color: selected ? accent : AppColors.borderSubtle,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_icon(status), color: accent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              status.localized(context.l10n),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _hint(context, status),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: selected
                            ? Icon(
                                Icons.check_circle_rounded,
                                key: ValueKey(status),
                                color: accent,
                              )
                            : Icon(
                                Icons.circle_outlined,
                                key: ValueKey('${status}_off'),
                                color: AppColors.borderSubtle,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
