import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/action_key.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/farmer_app.dart';
import '../../shared/providers/repository_providers.dart';
import '../../shared/providers/store_data.dart';
import '../../shared/utils/date_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/photo_picker.dart';
import '../../shared/utils/sent_photos.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/choice_grid.dart';
import '../../shared/widgets/farm_picker.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/photo_grid.dart';
import '../../shared/widgets/setting_row.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/step_form.dart';
import '../../shared/widgets/ux_components.dart';

/// The result of a soil or water test, for the farmer: what to do in plain
/// words, and photos of the paper.
class AddReportScreen extends ConsumerStatefulWidget {
  const AddReportScreen({super.key, this.farmId});

  final String? farmId;

  @override
  ConsumerState<AddReportScreen> createState() => _AddReportScreenState();
}

class _AddReportScreenState extends ConsumerState<AddReportScreen> {
  static const _most = 10;

  late String? _farmId = widget.farmId;
  final _note = TextEditingController();
  final _photos = <XFile>[];
  final _sent = SentPhotos();
  final _actionKey = newActionKey();
  ReportKind _kind = ReportKind.soil;
  DateTime _day = DateUtils.dateOnly(DateTime.now());
  bool _checked = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  bool get _isEmpty => _photos.isEmpty && _note.text.trim().isEmpty;

  Future<void> _addPhoto() async {
    final photo = await PhotoPicker.pick(context);
    if (photo != null && mounted) setState(() => _photos.add(photo));
  }

  Future<void> _chooseDay() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateUtils.addDaysToDate(today, -730),
      lastDate: today,
    );
    if (day != null && mounted) setState(() => _day = day);
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _checked = true);
    if (_farmId == null || _isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final urls = await _sent.send(
        ref.read(uploadServiceProvider),
        _photos,
        'farm_report',
      );
      final note = _note.text.trim();
      await ref.read(storeProvider).addReport(
            _farmId!,
            kind: _kind,
            day: _day,
            note: note.isEmpty ? null : note,
            photoUrls: urls,
            actionKey: _actionKey,
          );
      if (!mounted) return;
      showShineToast(context, context.l10n.reportSent);
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = formatApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final missing =
        [_farmId == null, _isEmpty].where((isMissing) => isMissing).length;
    return Scaffold(
      body: AppBackground(
        header: PageHeader(title: l10n.addReport, leading: const BackButton()),
        child: IgnorePointer(
          ignoring: _busy,
          child: StepPage(
            children: [
              SectionHeader(title: l10n.whichFarm, atTop: true),
              FarmPicker(
                farmId: _farmId,
                onChosen: (id) => setState(() => _farmId = id),
                fixed: widget.farmId != null,
                missing: _checked,
              ),
              SectionHeader(title: l10n.whatWasTested),
              _sides(
                ChoiceGrid<ReportKind>(
                  values: ReportKind.values,
                  selected: _kind,
                  nameOf: (kind) => switch (kind) {
                    ReportKind.soil => l10n.soil,
                    ReportKind.water => l10n.water,
                  },
                  onSelected: (kind) => setState(() => _kind = kind),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              RowGroup(
                children: [
                  SettingRow(
                    icon: Icons.event_rounded,
                    title: l10n.dayOfTest,
                    value: dayName(context, _day),
                    onTap: () => unawaited(_chooseDay()),
                  ),
                ],
              ),
              SectionHeader(title: l10n.reportNote),
              _sides(
                TextField(
                  controller: _note,
                  minLines: 3,
                  maxLines: 8,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: l10n.reportNoteHint,
                    hintMaxLines: 3,
                    counterText: '',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              SectionHeader(title: l10n.photosOfReport),
              PhotoGrid(
                photos: _photos,
                max: _most,
                onAdd: () => unawaited(_addPhoto()),
                onRemove: (i) => setState(() => _photos.removeAt(i)),
              ),
              if (_checked && _isEmpty)
                _sides(
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                      l10n.reportNeeds,
                      style: Theme.of(context)
                          .textTheme
                          .labelLarge
                          ?.copyWith(color: AppColors.error),
                    ),
                  ),
                ),
              if (_error != null)
                _sides(
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: FriendlyErrorBanner(
                      message: _error!,
                      icon: Icons.error_outline_rounded,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: StepAction(
        label: l10n.sendReport,
        busy: _busy,
        missing: _checked ? missing : 0,
        onPressed: () => unawaited(_save()),
      ),
    );
  }

  Widget _sides(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: child,
      );
}
