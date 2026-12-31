import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_toast.dart';
import '../account/password_reset_steps.dart';

/// First whose password it is, then the three steps to a new one.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  String? _chosen;

  @override
  void initState() {
    super.initState();
    unawaited(_fillLastId());
  }

  Future<void> _fillLastId() async {
    final id = await AuthNotifier.loadLastEmployeeId();
    if (mounted && id != null && _id.text.isEmpty) _id.text = id;
  }

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  void _continue() {
    if (!_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _chosen = _id.text.trim().toUpperCase());
  }

  void _done() {
    showShineToast(context, context.l10n.passwordUpdatedSignIn);
    context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final chosen = _chosen;
    return Scaffold(
      body: AppBackground(
        maxWidth: 440,
        header: PageHeader(
          title: l10n.forgotPasswordTitle,
          leading: BackButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutes.login),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: chosen == null
              ? Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.lg,
                    children: [
                      Text(l10n.forgotYourPassword, style: text.bodyLarge),
                      TextFormField(
                        controller: _id,
                        autocorrect: false,
                        enableSuggestions: false,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: l10n.employeeId,
                          hintText: l10n.employeeIdHint,
                        ),
                        onFieldSubmitted: (_) => _continue(),
                        validator: (id) => (id ?? '').trim().isEmpty
                            ? l10n.enterEmployeeId
                            : null,
                      ),
                      ShinePrimaryButton(
                        label: l10n.continueLabel,
                        onPressed: _continue,
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${l10n.employeeId} · $chosen',
                            style: text.titleMedium,
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _chosen = null),
                          child: Text(l10n.change),
                        ),
                      ],
                    ),
                    PasswordResetSteps(
                      key: ValueKey(chosen),
                      employeeId: chosen,
                      onDone: _done,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
