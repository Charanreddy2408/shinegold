import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/motion/morph_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../account/new_password_fields.dart';
import 'sign_in_body.dart';

/// Executives and admins: an employee ID and a password.
class StaffSignIn extends ConsumerStatefulWidget {
  const StaffSignIn({super.key, required this.same, required this.onSignedIn});

  final SameWords same;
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

  /// What was typed is wrong, not the signal or the server.
  bool _wrong = false;
  int _mistakes = 0;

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
    if (_error == null) return;
    setState(() {
      _error = null;
      _wrong = false;
    });
  }

  Future<void> _signIn() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      setState(() => _mistakes++);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _wrong = false;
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
        _busy = false;
        _wrong = message.contains('Invalid employee ID');
        _error = _wrong ? context.l10n.invalidCredentials : message;
        if (_wrong) _mistakes++;
      });
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Form(
      key: _form,
      // What was wrong stops being red as soon as it is right.
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: AutofillGroup(
        child: SignInBody(
          busy: _busy,
          onSignIn: _signIn,
          forgotLabel: l10n.forgotPassword,
          onForgot: () => context.push(AppRoutes.forgotPassword),
          same: widget.same,
          help: l10n.useEmployeeCredentials,
          mistakes: _mistakes,
          wrong: _wrong,
          error: _error,
          note: AppConfig.showDemoCredentials
              ? Text(
                  l10n.demoCredentials,
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                )
              : null,
          fields: [
            TextFormField(
              controller: _id,
              onChanged: (_) => _clearError(),
              autocorrect: false,
              enableSuggestions: false,
              textCapitalization: TextCapitalization.characters,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                prefixIcon:
                    FieldIcon(key: widget.same.icon, Icons.badge_rounded),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: MorphText(key: widget.same.name, l10n.employeeId),
                ),
                hintText: l10n.employeeIdHint,
              ),
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
              errorBuilder: missingInField,
              validator: (id) =>
                  (id ?? '').trim().isEmpty ? l10n.enterEmployeeId : null,
            ),
            PasswordField(
              controller: _password,
              focusNode: _passwordFocus,
              label: l10n.password,
              leading: const FieldIcon(Icons.lock_rounded),
              hint: AutofillHints.password,
              onChanged: (_) => _clearError(),
              onSubmitted: _signIn,
              errorBuilder: missingInField,
              validator: (password) =>
                  (password ?? '').isEmpty ? l10n.enterPassword : null,
            ),
          ],
        ),
      ),
    );
  }
}
