import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/ux_components.dart';
import '../../account/new_password_fields.dart';

Future<void> showChangeFarmerPassword(BuildContext context) async {
  final done = await showShineSheetBody<bool>(
    context: context,
    builder: (_) => const _ChangePasswordSheet(),
  );
  if (done == true && context.mounted) {
    showShineToast(context, context.l10n.passwordChanged);
  }
}

class _ChangePasswordSheet extends ConsumerStatefulWidget {
  const _ChangePasswordSheet();

  @override
  ConsumerState<_ChangePasswordSheet> createState() =>
      _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends ConsumerState<_ChangePasswordSheet> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _nextFocus = FocusNode();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _nextFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).changeFarmerPassword(
            current: _current.text,
            next: _next.text,
          );
      TextInput.finishAutofillContext();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final l10n = context.l10n;
      setState(() {
        _busy = false;
        _error = switch (errorStatus(e)) {
          400 => l10n.wrongPasswordNow,
          429 => l10n.tooManyPinTries,
          _ => formatApiError(e),
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ShineSheetBody(
      title: l10n.changePassword,
      subtitle: l10n.passwordHelp,
      footer: ShinePrimaryButton(
        label: l10n.savePassword,
        isLoading: _busy,
        onPressed: _save,
      ),
      child: Form(
        key: _form,
        // What was wrong stops being red as soon as it is right.
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              PasswordField(
                controller: _current,
                label: l10n.passwordNow,
                hint: AutofillHints.password,
                action: TextInputAction.next,
                onSubmitted: _nextFocus.requestFocus,
                validator: (typed) =>
                    (typed ?? '').isEmpty ? l10n.enterPassword : null,
              ),
              FarmerPasswordField(
                controller: _next,
                focusNode: _nextFocus,
                onSubmitted: _save,
              ),
              if (_error != null)
                FriendlyErrorBanner(
                  message: _error!,
                  icon: Icons.error_outline_rounded,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
