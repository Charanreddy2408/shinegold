import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/mobile_number.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_sheet.dart';
import '../../shared/widgets/ux_components.dart';
import '../account/pin_field.dart';

/// Farmers: a mobile number and a PIN, both on the number pad.
class FarmerSignIn extends ConsumerStatefulWidget {
  const FarmerSignIn({super.key, required this.onSignedIn});

  final Future<void> Function() onSignedIn;

  @override
  ConsumerState<FarmerSignIn> createState() => _FarmerSignInState();
}

class _FarmerSignInState extends ConsumerState<FarmerSignIn> {
  final _form = GlobalKey<FormState>();
  final _mobile = TextEditingController();
  final _pin = TextEditingController();
  final _pinFocus = FocusNode();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_fillLastMobile());
  }

  Future<void> _fillLastMobile() async {
    final mobile = await AuthNotifier.loadLastFarmerMobile();
    if (mounted && mobile != null && _mobile.text.isEmpty) {
      _mobile.text = mobile;
    }
  }

  @override
  void dispose() {
    _mobile.dispose();
    _pin.dispose();
    _pinFocus.dispose();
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
          .loginFarmer(tenDigitMobile(_mobile.text)!, _pin.text);
      TextInput.finishAutofillContext();
      await widget.onSignedIn();
    } catch (e) {
      if (!mounted) return;
      final l10n = context.l10n;
      _pin.clear();
      setState(() {
        _error = switch (errorStatus(e)) {
          401 => l10n.wrongMobileOrPin,
          403 => l10n.farmerLoginOff,
          429 => l10n.tooManyPinTries,
          _ => userFacingErrorMessage(e),
        };
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _forgot() => showShineSheet<void>(
        context: context,
        title: context.l10n.forgotPin,
        builder: (context) => Text(
          context.l10n.forgotPinHelp,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );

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
            Text(l10n.farmerSignInHelp, style: text.bodyLarge),
            TextFormField(
              controller: _mobile,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.telephoneNumberNational,
              ],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9+ -]')),
              ],
              style: text.titleLarge,
              decoration: InputDecoration(
                labelText: l10n.mobileNumber,
                prefixText: '+91 ',
                errorMaxLines: 3,
              ),
              onChanged: (typed) {
                _clearError();
                // All ten are in: on to the PIN without looking for it.
                if (typed.length == 10 && tenDigitMobile(typed) != null) {
                  _pinFocus.requestFocus();
                }
              },
              onFieldSubmitted: (_) => _pinFocus.requestFocus(),
              validator: (typed) => tenDigitMobile(typed ?? '') == null
                  ? l10n.enterValidMobile
                  : null,
            ),
            PinField(
              controller: _pin,
              focusNode: _pinFocus,
              label: l10n.pinSixDigits,
              onChanged: (_) => _clearError(),
              onComplete: () {
                if (tenDigitMobile(_mobile.text) != null) unawaited(_signIn());
              },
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
                onPressed: _busy ? null : _forgot,
                child: Text(l10n.forgotPin),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
