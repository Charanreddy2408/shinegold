import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/network/trouble.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/interaction.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/farm_data.dart';
import '../../shared/providers/repository_providers.dart';
import '../../shared/services/answers_draft.dart';
import '../../shared/utils/contact_launcher.dart';
import '../../shared/utils/enum_l10n.dart';
import '../../shared/utils/interaction_timeline_label.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/choice_group.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/step_form.dart';
import '../../shared/widgets/ux_components.dart';
import 'lead_form.dart';
import 'lead_page.dart';
import 'lead_people.dart';
import 'lead_words.dart';

/// A lead opened by its id, also when the page is opened from a link and the
/// list has not been seen yet.
class EditLeadScreen extends ConsumerStatefulWidget {
  const EditLeadScreen({super.key, required this.id, this.lead});

  final String id;
  final FarmerInteraction? lead;

  @override
  ConsumerState<EditLeadScreen> createState() => _EditLeadScreenState();
}

class _EditLeadScreenState extends ConsumerState<EditLeadScreen> {
  late FarmerInteraction? _lead = widget.lead;

  @override
  void initState() {
    super.initState();
    if (_lead != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(leadsProvider.notifier).ensure());
    });
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(leadsProvider);
    final lead = _lead ??=
        saved.data?.where((lead) => lead.id == widget.id).firstOrNull;
    if (lead != null) {
      return ref.watch(leadPeopleProvider).mayChange(lead)
          ? InteractionFormScreen(existing: lead)
          : LeadPage(lead: lead);
    }
    final l10n = context.l10n;
    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          title: l10n.editInteractionTitle,
          leading: const BackButton(),
        ),
        child: saved.isFirstLoad || saved.refreshing
            ? const _FormSkeleton()
            : saved.error != null
                ? ShineEmptyState.error(
                    context: context,
                    message: formatApiError(saved.error!),
                    error: saved.error,
                    onRetry: () => ref.read(leadsProvider.notifier).refresh(),
                  )
                : ShineEmptyState(
                    icon: Icons.search_off_rounded,
                    title: l10n.noLeadsFound,
                  ),
      ),
    );
  }
}

/// A new lead, or one to change. Unfinished answers are kept on the phone.
class InteractionFormScreen extends ConsumerStatefulWidget {
  const InteractionFormScreen({super.key, this.existing});

  final FarmerInteraction? existing;

  @override
  ConsumerState<InteractionFormScreen> createState() =>
      _InteractionFormScreenState();
}

class _InteractionFormScreenState extends ConsumerState<InteractionFormScreen> {
  static const _sides = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.sm,
    AppSpacing.lg,
    0,
  );

  final _form = LeadForm();
  final _keys = {for (final f in LeadField.values) f: GlobalKey()};
  final _focus = {for (final f in LeadField.values) f: FocusNode()};
  late final _draft = AnswersDraft.lead(
    userId: ref.read(currentUserProvider)?.id ?? '',
    leadId: widget.existing?.id ?? 'new',
  );

  /// What the form holds when nothing has been typed yet.
  late final Map<String, dynamic> _start;
  Timer? _saveDebounce;
  bool _checked = false;
  bool _restored = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final lead = widget.existing;
    if (lead != null) _form.show(lead);
    _start = _form.toJson();
    unawaited(_restore());
  }

  @override
  void dispose() {
    if (_saveDebounce?.isActive ?? false) unawaited(_keep());
    _saveDebounce?.cancel();
    _form.dispose();
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  bool get _touched => !mapEquals(_form.toJson(), _start);

  Future<void> _restore() async {
    final kept = await _draft.load();
    if (!mounted || kept.isEmpty || _touched) return;
    setState(() {
      _form.fill(kept);
      _restored = true;
    });
  }

  Future<void> _keep() {
    _saveDebounce?.cancel();
    return _touched ? _draft.save(_form.toJson()) : _draft.clear();
  }

  void _changed() {
    setState(() {});
    _saveDebounce?.cancel();
    _saveDebounce = Timer(
      const Duration(milliseconds: 400),
      () => unawaited(_keep()),
    );
  }

  void _startAgain() {
    final before = _form.toJson();
    setState(() {
      _form.fill(_start);
      _restored = false;
      _checked = false;
      _error = null;
    });
    unawaited(_keep());
    showShineToast(
      context,
      context.l10n.formCleared,
      onUndo: () {
        if (!mounted) return;
        _form.fill(before);
        _changed();
      },
    );
  }

  String? _errorOf(LeadField field) =>
      _checked ? _form.problem(field, context.l10n) : null;

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _checked = true);
    final missing =
        LeadField.values.where((f) => _errorOf(f) != null).firstOrNull;
    if (missing != null) {
      if (_form.text.containsKey(missing)) _focus[missing]!.requestFocus();
      final target = _keys[missing]!.currentContext;
      if (target != null) scrollToAnswer(target);
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final leads = ref.read(interactionRepositoryProvider);
    final list = ref.read(leadsProvider.notifier);
    final id = widget.existing?.id;
    try {
      final lead = id == null
          ? await leads.create(_form.toCreate(), actionKey: _form.actionKey)
          : await leads.update(id, _form.toUpdate());
      _saveDebounce?.cancel();
      await _draft.clear();
      // The list shows it at once and then asks the server again.
      unawaited(
        list.change(
          apply: (all) => id == null
              ? [lead, ...all]
              : [for (final old in all) old.id == id ? lead : old],
          send: () async {},
        ),
      );
      if (!mounted) return;
      final l10n = context.l10n;
      showShineToast(
        context,
        id == null ? l10n.interactionSaved : l10n.interactionUpdated,
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        // A server from before admins had leads refuses them.
        final tooOld = Trouble.of(e) == Trouble.notAllowed &&
            ref.read(leadPeopleProvider).isAdmin;
        _error = context.l10n.leadNotSaved(
          tooOld ? context.l10n.leadsNotOn : formatApiError(e),
        );
      });
      unawaited(_keep());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lead = widget.existing;
    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          title: lead?.farmerName ?? l10n.recordInteractionButton,
          subtitle: lead == null
              ? l10n.captureProspectFarmerDetails
              : l10n.editInteractionTitle,
          leading: const BackButton(),
        ),
        child: IgnorePointer(
          ignoring: _saving,
          child: StepPage(
            children: [
              Padding(
                padding: _sides,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [
                    if (_restored)
                      FriendlyErrorBanner(
                        message: l10n.keptYourAnswers,
                        icon: Icons.history_rounded,
                        isError: false,
                        actionLabel: l10n.startAgain,
                        onRetry: _startAgain,
                      ),
                    if (lead != null)
                      FarmerContactActions(
                        mobile: lead.phoneNumber,
                        farmerName: lead.farmerName,
                      ),
                    ..._questions(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: FriendlyErrorBanner(
                message: _error!,
                icon: Icons.error_outline_rounded,
              ),
            ),
          StepAction(
            label: lead == null ? l10n.saveInteraction : l10n.saveChanges,
            busy: _saving,
            missing: _checked
                ? LeadField.values.where((f) => _errorOf(f) != null).length
                : 0,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  List<Widget> _questions(BuildContext context) {
    final l10n = context.l10n;
    return [
      _text(
        LeadField.farmer,
        l10n.farmerName,
        capitals: TextCapitalization.words,
        max: 255,
      ),
      _text(
        LeadField.phone,
        l10n.mobileNumber,
        keyboard: TextInputType.phone,
        allowed: RegExp(r'[\d+ ]'),
        max: 16,
      ),
      _text(
        LeadField.place,
        l10n.landLocationInput,
        hint: l10n.landLocationHint,
        capitals: TextCapitalization.words,
        max: 500,
      ),
      _text(
        LeadField.acres,
        l10n.acres,
        keyboard: const TextInputType.numberWithOptions(decimal: true),
        allowed: RegExp(r'^\d{0,5}\.?\d{0,2}'),
        action: TextInputAction.done,
      ),
      ChoiceGroup<String>(
        key: _keys[LeadField.crop],
        label: l10n.currentCropInput,
        values: leadCrops,
        selected: _form.crop,
        nameOf: (crop) => leadCropName(l10n, crop),
        error: _errorOf(LeadField.crop),
        onSelected: (crop) {
          _form.crop = crop;
          _changed();
        },
      ),
      if (_form.crop == otherCrop)
        _text(
          LeadField.otherCrop,
          l10n.specifyCrop,
          capitals: TextCapitalization.words,
          action: TextInputAction.done,
          max: 255,
        ),
      ChoiceGroup<InteractionTimeline>(
        key: _keys[LeadField.when],
        label: l10n.planningToTake,
        values: interactionTimelineOptions,
        selected: _form.when,
        nameOf: (when) => interactionTimelineLabel(context, when),
        error: _errorOf(LeadField.when),
        onSelected: (when) {
          _form.when = when;
          _changed();
        },
      ),
      ChoiceGroup<InteractionStatus>(
        key: _keys[LeadField.ready],
        label: l10n.onboardingStatusLabel,
        values: InteractionStatus.values,
        selected: _form.ready,
        nameOf: (ready) => ready.localized(l10n),
        error: _errorOf(LeadField.ready),
        onSelected: (ready) {
          _form.ready = ready;
          _changed();
        },
      ),
      _text(
        LeadField.notes,
        l10n.notesOptionalInput,
        capitals: TextCapitalization.sentences,
        action: TextInputAction.newline,
        lines: 5,
        max: 2000,
      ),
    ];
  }

  Widget _text(
    LeadField field,
    String label, {
    String? hint,
    TextInputType? keyboard,
    RegExp? allowed,
    int? max,
    TextCapitalization capitals = TextCapitalization.none,
    TextInputAction action = TextInputAction.next,
    int lines = 1,
  }) =>
      TextField(
        key: _keys[field],
        controller: _form.text[field],
        focusNode: _focus[field],
        keyboardType:
            keyboard ?? (lines > 1 ? TextInputType.multiline : null),
        inputFormatters: [
          if (allowed != null) FilteringTextInputFormatter.allow(allowed),
          if (max != null) LengthLimitingTextInputFormatter(max),
        ],
        textCapitalization: capitals,
        textInputAction: action,
        minLines: lines > 1 ? 2 : 1,
        maxLines: lines,
        // These are the farmer's details, not the phone owner's.
        autofillHints: null,
        onChanged: (_) => _changed(),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: _errorOf(field),
          errorMaxLines: 3,
        ),
      );
}

class _FormSkeleton extends StatelessWidget {
  const _FormSkeleton();

  @override
  Widget build(BuildContext context) => ShineShimmer(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            for (var i = 0; i < 5; i++)
              const Padding(
                padding: EdgeInsets.only(bottom: AppSpacing.lg),
                child: SkeletonBone(height: 56, radius: AppSpacing.radiusMd),
              ),
          ],
        ),
      );
}
