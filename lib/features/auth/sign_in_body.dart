import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/shine_buttons.dart';

/// The fields of a sign-in form, with the button held at the bottom. Whatever
/// the language, the text size or the keyboard does, the button stays in sight
/// and only the fields scroll.
class SignInBody extends StatelessWidget {
  const SignInBody({
    super.key,
    required this.fields,
    required this.busy,
    required this.onSignIn,
    required this.forgotLabel,
    required this.onForgot,
  });

  final List<Widget> fields;
  final bool busy;
  final VoidCallback onSignIn;
  final String forgotLabel;
  final VoidCallback onForgot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: fields,
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ShinePrimaryButton(
                  label: l10n.signIn,
                  isLoading: busy,
                  onPressed: onSignIn,
                ),
                SlowOperationNotice(
                  active: busy,
                  message: l10n.stillConnecting,
                ),
                TextButton(
                  onPressed: busy ? null : onForgot,
                  child: Text(forgotLabel, textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
