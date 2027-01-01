import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_spacing.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/icon_swap.dart';

/// 111111, 123456 and 654321: the first ones anybody would try.
bool isEasyPassword(String password) {
  final steps = {
    for (var i = 1; i < password.length; i++)
      password.codeUnitAt(i) - password.codeUnitAt(i - 1),
  };
  return steps.length == 1 && steps.first.abs() <= 1;
}

/// A password that can be shown, for checking it in bright light.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.leading,
    this.focusNode,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.action = TextInputAction.done,
    this.shown = false,
    this.errorBuilder,
  });

  final TextEditingController controller;
  final String label;

  /// One of [AutofillHints], so the phone can fill it in or save it.
  final String hint;

  /// In front of the field, such as a lock.
  final Widget? leading;
  final FocusNode? focusNode;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;
  final TextInputAction action;

  /// Starts readable: for a new one that two people choose together.
  final bool shown;

  /// How what is missing is written, when not in the usual way.
  final FormFieldErrorBuilder? errorBuilder;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  late bool _hidden = !widget.shown;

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
        errorBuilder: widget.errorBuilder,
        decoration: InputDecoration(
          prefixIcon: widget.leading,
          labelText: widget.label,
          errorMaxLines: 3,
          suffixIcon: IconButton(
            tooltip:
                _hidden ? context.l10n.showPassword : context.l10n.hidePassword,
            icon: IconSwap.icon(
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
            validator: (text) =>
                (text ?? '').length < minLength ? l10n.passwordTooShort : null,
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

/// One new password for a farmer, readable while it is chosen so it need not
/// be typed twice.
class FarmerPasswordField extends StatelessWidget {
  const FarmerPasswordField({
    super.key,
    required this.controller,
    this.focusNode,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PasswordField(
      controller: controller,
      focusNode: focusNode,
      label: l10n.newPassword,
      hint: AutofillHints.newPassword,
      shown: true,
      onSubmitted: onSubmitted,
      validator: (typed) {
        final password = typed ?? '';
        if (password.length < NewPasswordFields.minLength) {
          return l10n.passwordTooShort;
        }
        return isEasyPassword(password) ? l10n.passwordTooEasy : null;
      },
    );
  }
}
