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
import '../../account/pin_field.dart';

Future<void> showChangePinSheet(BuildContext context) async {
  final done = await showShineSheetBody<bool>(
    context: context,
    builder: (_) => const _ChangePinSheet(),
  );
  if (done == true && context.mounted) {
    showShineToast(context, context.l10n.pinChanged);
  }
}

class _ChangePinSheet extends ConsumerStatefulWidget {
  const _ChangePinSheet();

  @override
  ConsumerState<_ChangePinSheet> createState() => _ChangePinSheetState();
}

class _ChangePinSheetState extends ConsumerState<_ChangePinSheet> {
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
      await ref.read(authProvider.notifier).changeFarmerPin(
            currentPin: _current.text,
            newPin: _next.text,
          );
      TextInput.finishAutofillContext();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      final l10n = context.l10n;
      setState(() {
        _busy = false;
        _error = switch (errorStatus(e)) {
          400 => l10n.wrongCurrentPin,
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
      title: l10n.changePin,
      subtitle: l10n.newPinHelp,
      footer: ShinePrimaryButton(
        label: l10n.savePin,
        isLoading: _busy,
        onPressed: _save,
      ),
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              PinField(
                controller: _current,
                label: l10n.currentPin,
                onComplete: _nextFocus.requestFocus,
              ),
              PinField(
                controller: _next,
                focusNode: _nextFocus,
                label: l10n.newPin,
                hint: AutofillHints.newPassword,
                hidden: false,
                validator: (pin) => isEasyPin(pin!) ? l10n.pinTooEasy : null,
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
