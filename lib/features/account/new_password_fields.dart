import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_spacing.dart';
import '../../shared/utils/l10n_ext.dart';

/// A password that can be shown, for checking it in bright light.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.focusNode,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.action = TextInputAction.done,
  });

  final TextEditingController controller;
  final String label;

  /// One of [AutofillHints], so the phone can fill it in or save it.
  final String hint;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;
  final TextInputAction action;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        obscureText: _hidden,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: [widget.hint],
        textInputAction: widget.action,
        onChanged: widget.onChanged,
        onFieldSubmitted: (_) => widget.onSubmitted?.call(),
        validator: widget.validator,
        decoration: InputDecoration(
          labelText: widget.label,
          errorMaxLines: 3,
          suffixIcon: IconButton(
            tooltip:
                _hidden ? context.l10n.showPassword : context.l10n.hidePassword,
            icon: Icon(
              _hidden
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
      );
}

/// A new password, typed twice. Put it in a [Form].
class NewPasswordFields extends StatelessWidget {
  const NewPasswordFields({
    super.key,
    required this.password,
    required this.again,
    this.onSubmitted,
  });

  static const minLength = 6;

  final TextEditingController password;
  final TextEditingController again;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AutofillGroup(
      child: Column(
        spacing: AppSpacing.lg,
        children: [
          PasswordField(
            controller: password,
            label: l10n.newPassword,
            hint: AutofillHints.newPassword,
            action: TextInputAction.next,
            validator: (text) => (text ?? '').length < minLength
                ? l10n.passwordTooShort
                : null,
          ),
          PasswordField(
            controller: again,
            label: l10n.confirmNewPassword,
            hint: AutofillHints.newPassword,
            onSubmitted: onSubmitted,
            validator: (text) =>
                text != password.text ? l10n.passwordsDoNotMatch : null,
          ),
        ],
      ),
    );
  }
}
