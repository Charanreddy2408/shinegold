import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/ux_components.dart';
import '../account/new_password_fields.dart';

/// Executives and admins: an employee ID and a password.
class StaffSignIn extends ConsumerStatefulWidget {
  const StaffSignIn({super.key, required this.onSignedIn});

  final Future<void> Function() onSignedIn;

  @override
  ConsumerState<StaffSignIn> createState() => _StaffSignInState();
}

class _StaffSignInState extends ConsumerState<StaffSignIn> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_fillLastId());
  }

  Future<void> _fillLastId() async {
    final id =
        await AuthNotifier.loadLastEmployeeId() ?? AppConfig.defaultEmployeeId;
    if (mounted && _id.text.isEmpty) _id.text = id;
  }

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _signIn() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authProvider.notifier)
          .login(_id.text.trim(), _password.text);
      // Offers to save the password, now that it is known to be right.
      TextInput.finishAutofillContext();
      await widget.onSignedIn();
    } catch (e) {
      if (!mounted) return;
      final message = userFacingErrorMessage(e);
      setState(() {
        _error = message.contains('Invalid employee ID')
            ? context.l10n.invalidCredentials
            : message;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Form(
      key: _form,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            Text(l10n.useEmployeeCredentials, style: text.bodyLarge),
            TextFormField(
              controller: _id,
              onChanged: (_) => _clearError(),
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.employeeId,
                hintText: l10n.employeeIdHint,
              ),
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
              validator: (id) =>
                  (id ?? '').trim().isEmpty ? l10n.enterEmployeeId : null,
            ),
            PasswordField(
              controller: _password,
              focusNode: _passwordFocus,
              label: l10n.password,
              hint: AutofillHints.password,
              onChanged: (_) => _clearError(),
              onSubmitted: _signIn,
              validator: (password) =>
                  (password ?? '').isEmpty ? l10n.enterPassword : null,
            ),
            if (_error != null)
              FriendlyErrorBanner(
                message: _error!,
                icon: Icons.error_outline_rounded,
              ),
            Column(
              children: [
                ShinePrimaryButton(
                  label: l10n.signIn,
                  isLoading: _busy,
                  onPressed: _signIn,
                ),
                SlowOperationNotice(
                  active: _busy,
                  message: l10n.stillConnecting,
                ),
              ],
            ),
            Center(
              child: TextButton(
                onPressed:
                    _busy ? null : () => context.push(AppRoutes.forgotPassword),
                child: Text(l10n.forgotPassword),
              ),
            ),
            if (AppConfig.showDemoCredentials)
              Text(
                l10n.demoCredentials,
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
