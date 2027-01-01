import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/procurement_data.dart';
import '../../../shared/services/answers_draft.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/step_form.dart';
import '../../../shared/widgets/ux_components.dart';
import '../pickup_screen.dart';
import '../widgets/pickup_slip.dart';
import '../widgets/signature_pad.dart';
import 'crate_bar.dart';
import 'crates_step.dart';
import 'grade_step.dart';
import 'weigh_answers.dart';

/// At the farm with the scale: the crates, then grade and price, then the
/// farmer's signature. Works without signal, and nothing typed is lost.
class WeighScreen extends ConsumerStatefulWidget {
  const WeighScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<WeighScreen> createState() => _WeighScreenState();
}

class _WeighScreenState extends ConsumerState<WeighScreen>
    with WidgetsBindingObserver {
  static const _last = 2;

  final _answers = WeighAnswers();
  late final _draft = AnswersDraft.weighing(
    userId: ref.read(currentUserProvider)?.id ?? '',
    pickupId: widget.id,
  );
  final _checked = <int>{};
  int _step = 0;
  bool _typing = false;
  bool _restored = false;
  bool _saving = false;

  /// Saved and on the way out: the pickup is no longer one to weigh.
  bool _done = false;
  String? _error;
  DateTime _at = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(pickupsProvider.notifier).ensure());
      unawaited(ref.read(cropRatesProvider.notifier).ensure());
    });
    unawaited(_restore());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    final typing = View.of(context).viewInsets.bottom > 0;
    if (typing != _typing) setState(() => _typing = typing);
  }

  Future<void> _restore() async {
    final kept = await _draft.load();
    if (!mounted || _answers.crates.isNotEmpty) return;
    final refused = ref
        .read(pickupsProvider)
        .data
        ?.where((pickup) => pickup.id == widget.id)
        .firstOrNull
        ?.refused;
    if (kept.isEmpty && refused == null) return;
    setState(() {
      kept.isEmpty ? _answers.take(refused!.$1) : _answers.fill(kept);
      _restored = true;
    });
  }

  void _changed() {
    setState(() {});
    // Every crate at once: phones die on a farm.
    unawaited(_draft.save(_answers.toJson()));
  }

  void _startAgain() {
    final before = _answers.toJson();
    setState(() {
      _answers.fill(const {});
      _restored = false;
      _checked.clear();
    });
    unawaited(_draft.clear());
    showShineToast(
      context,
      context.l10n.formCleared,
      onUndo: () {
        if (!mounted) return;
        _answers.fill(before);
        _changed();
      },
    );
  }

  int get _missing => !_checked.contains(_step)
      ? 0
      : switch (_step) {
          0 => _answers.crates.isEmpty ? 1 : 0,
          1 => (_answers.grade == null ? 1 : 0) +
              (_answers.cut > 0 && _answers.reason == null ? 1 : 0),
          _ => _answers.signature == null ? 1 : 0,
        };

  void _goTo(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = step;
      _error = null;
      if (step == _last) _at = DateTime.now();
    });
  }

  void _next(Pickup pickup, int rate) {
    if (_step == 0 && _answers.typed > 0) {
      _answers.addTyped();
      _changed();
    }
    setState(() => _checked.add(_step));
    if (_missing > 0) return;
    if (_step < _last) {
      _goTo(_step + 1);
    } else {
      unawaited(_save(pickup, rate));
    }
  }

  Future<void> _save(Pickup pickup, int rate) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _done = true;
      _error = null;
    });
    try {
      final sent = await ref
          .read(procurementProvider)
          .weigh(pickup.id, _answers.toWeighing(rate: rate, at: _at));
      await _draft.clear();
      if (!mounted) return;
      unawaited(HapticFeedback.mediumImpact());
      final l10n = context.l10n;
      showShineToast(context, sent ? l10n.weighingSaved : l10n.weighingKept);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.pickup(pickup.id));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _done = false;
        _error = formatApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pickup = ref.watch(
      pickupsProvider.select(
        (saved) => saved.data?.where((p) => p.id == widget.id).firstOrNull,
      ),
    );
    // Loading, gone, or weighed already: its own page says which.
    if (pickup == null || (pickup.stage != PickupStage.planned && !_done)) {
      return PickupScreen(id: widget.id);
    }
    final rate = ref
        .watch(cropRatesProvider)
        .data
        ?.where((r) => r.crop.toLowerCase() == pickup.crop.toLowerCase())
        .firstOrNull;
    final paise = _answers.grade == null ? 0 : rate?.of(_answers.grade!) ?? 0;
    final names = [l10n.stepWeigh, l10n.stepGrade, l10n.stepSign];

    return PopScope(
      canPop: !_saving && _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _goTo(_step - 1);
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        bottomNavigationBar: _typing
            ? null
            : StepAction(
                label: _step == _last ? l10n.saveWeighing : l10n.next,
                missing: _missing,
                busy: _saving,
                above: _step == 0 ? CrateBar(answers: _answers) : null,
                onPressed: () => _next(pickup, paise),
              ),
        body: AppBackground(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PageHeader(
                title: names[_step],
                subtitle: '${pickup.farmName} · ${pickup.crop}',
                leading: IconButton(
                  onPressed: _saving
                      ? null
                      : _step > 0
                          ? () => _goTo(_step - 1)
                          : () => Navigator.of(context).maybePop(),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              ),
              StepProgress(step: _step, count: _last + 1),
            ],
          ),
          child: IgnorePointer(
            ignoring: _saving,
            child: AnimatedSwitcher(
              duration:
                  AppMotion.reduced(context) ? Duration.zero : AppMotion.quick,
              switchInCurve: AppMotion.easeOut,
              switchOutCurve: AppMotion.easeOut,
              child: StepPage(
                key: ValueKey(_step),
                children: [
                  if (_restored && _step == 0)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: FriendlyErrorBanner(
                        message: l10n.keptYourAnswers,
                        icon: Icons.history_rounded,
                        isError: false,
                        actionLabel: l10n.startAgain,
                        onRetry: _startAgain,
                      ),
                    ),
                  switch (_step) {
                    0 => CratesStep(
                        answers: _answers,
                        expectedKg: pickup.expectedKg,
                        missing: _missing > 0,
                        onChanged: _changed,
                      ),
                    1 => GradeStep(
                        answers: _answers,
                        rate: rate,
                        checked: _checked.contains(1),
                        onChanged: _changed,
                      ),
                    _ => _sign(pickup, paise),
                  },
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: FriendlyErrorBanner(
                        message: _error!,
                        icon: Icons.error_outline_rounded,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sign(Pickup pickup, int paise) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            PickupSlip(
              signed: false,
              pickup: pickup.copyWith(
                weighing: _answers.toWeighing(rate: paise, at: _at),
              ),
            ),
            SignaturePad(
              name: pickup.farmerName,
              initial: _answers.signature,
              onChanged: (signature) =>
                  setState(() => _answers.signature = signature),
            ),
          ],
        ),
      );
}
