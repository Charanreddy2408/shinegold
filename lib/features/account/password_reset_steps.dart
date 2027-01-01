import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_sheet.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/ux_components.dart';
import 'new_password_fields.dart';

/// A new password for the signed-in person, from their profile.
Future<void> showPasswordResetSheet(BuildContext context, String employeeId) =>
    showShineSheetBody(
      context: context,
      builder: (sheet) => ShineSheetBody(
        title: context.l10n.password,
        child: PasswordResetSteps(
          employeeId: employeeId,
          onDone: () {
            Navigator.pop(sheet);
            showShineToast(context, context.l10n.passwordUpdated);
          },
        ),
      ),
    );

/// Getting a new password takes three steps, and the admin does the second.
/// Shows all three with where you are now, so waiting makes sense.
class PasswordResetSteps extends ConsumerStatefulWidget {
  const PasswordResetSteps({
    super.key,
    required this.employeeId,
    required this.onDone,
  });

  final String employeeId;
  final VoidCallback onDone;

  @override
  ConsumerState<PasswordResetSteps> createState() => _PasswordResetStepsState();
}

class _PasswordResetStepsState extends ConsumerState<PasswordResetSteps> {
  static const _ask = 0;
  static const _wait = 1;
  static const _choose = 2;

  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _again = TextEditingController();
  late final AppLifecycleListener _life;

  /// Null until the server has said.
  int? _step;
  bool _busy = true;
  String? _error;
  String? _note;

  AuthNotifier get _auth => ref.read(authProvider.notifier);

  @override
  void initState() {
    super.initState();
    // People leave to call the admin and come back: look again by itself.
    _life = AppLifecycleListener(
      onResume: () {
        if (_step == _wait && !_busy) unawaited(_check());
      },
    );
    unawaited(_check());
  }

  @override
  void dispose() {
    _life.dispose();
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<int> _stepNow() async {
    final info = await _auth.checkPasswordResetStatus(widget.employeeId);
    return info.isApproved
        ? _choose
        : info.isPending
            ? _wait
            : _ask;
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _error = userFacingErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check({bool asked = false}) => _run(() async {
        final step = await _stepNow();
        if (!mounted) return;
        setState(() {
          _step = step;
          if (asked && step == _wait) _note = context.l10n.adminNotApprovedYet;
        });
      });

  Future<void> _request() => _run(() async {
        try {
          await _auth.requestPasswordReset(widget.employeeId);
        } catch (_) {
          // It may have been asked already, from here or another phone.
          final step = await _stepNow();
          if (step == _ask) rethrow;
          if (mounted) setState(() => _step = step);
          return;
        }
        if (mounted) setState(() => _step = _wait);
      });

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    await _run(() async {
      await _auth.setNewPassword(
        employeeId: widget.employeeId,
        newPassword: _password.text,
        confirmPassword: _again.text,
      );
      TextInput.finishAutofillContext();
      if (mounted) widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final step = _step;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, title) in [
          l10n.requestPasswordReset,
          l10n.adminApprovesPassword,
          l10n.chooseNewPassword,
        ].indexed)
          _Step(
            number: i + 1,
            title: title,
            state: step == null || i > step
                ? _StepState.later
                : i == step
                    ? _StepState.now
                    : _StepState.done,
            last: i == _choose,
            child: i != step ? null : _now(context, i),
          ),
        if (step == null && _busy)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.lg),
            child: LinearProgressIndicator(),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            child: FriendlyErrorBanner(
              message: _error!,
              icon: Icons.error_outline_rounded,
              onRetry: step == null ? _check : null,
            ),
          ),
      ],
    );
  }

  Widget _now(BuildContext context, int step) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return switch (step) {
      _ask => ShinePrimaryButton(
          label: l10n.requestPasswordResetButton,
          isLoading: _busy,
          onPressed: _request,
        ),
      _wait => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                _note ?? l10n.waitingAdminApproval,
                style: text.bodyMedium,
              ),
            ),
            ShineSecondaryButton(
              label: l10n.refreshStatus,
              icon: Icons.refresh_rounded,
              isLoading: _busy,
              onPressed: () => _check(asked: true),
            ),
          ],
        ),
      _ => Form(
          key: _form,
          // What was wrong stops being red as soon as it is right.
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              NewPasswordFields(
                password: _password,
                again: _again,
                onSubmitted: _save,
              ),
              ShinePrimaryButton(
                label: l10n.updatePassword,
                isLoading: _busy,
                onPressed: _save,
              ),
            ],
          ),
        ),
    };
  }
}

enum _StepState { done, now, later }

/// A numbered step with a line down to the next one.
class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.state,
    required this.last,
    this.child,
  });

  final int number;
  final String title;
  final _StepState state;
  final bool last;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final reached = state != _StepState.later;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          Column(
            children: [
              DecoratedBox(
                decoration: ShapeDecoration(
                  color: reached ? AppColors.leaf : AppColors.surfaceSunken,
                  shape: const CircleBorder(),
                ),
                child: SizedBox.square(
                  dimension: 32,
                  child: Center(
                    child: state == _StepState.done
                        ? const Icon(
                            Icons.check_rounded,
                            size: 20,
                            color: Colors.white,
                          )
                        : Text(
                            '$number',
                            textScaler: TextScaler.noScaling,
                            style: text.labelLarge?.copyWith(
                              color: reached
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                  ),
                ),
              ),
              if (!last)
                Expanded(
                  child: VerticalDivider(
                    width: 2,
                    thickness: 2,
                    color: state == _StepState.done
                        ? AppColors.leaf
                        : AppColors.hairline,
                  ),
                ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: AppSpacing.xs,
                bottom: last ? 0 : AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  Text(
                    title,
                    style: text.titleMedium?.copyWith(
                      color: reached ? null : AppColors.textSecondary,
                    ),
                  ),
                  if (child != null) child!,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
