import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/widgets/corners.dart';
import '../../shared/motion/morph_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/farmer_login.dart';
import '../../shared/utils/mobile_number.dart';
import '../../shared/widgets/shine_sheet.dart';
import '../account/new_password_fields.dart';
import 'sign_in_body.dart';

/// Farmers: a mobile number or a farmer ID, both on the number pad, and a
/// password.
class FarmerSignIn extends ConsumerStatefulWidget {
  const FarmerSignIn({super.key, required this.same, required this.onSignedIn});

  final SameWords same;
  final Future<void> Function() onSignedIn;

  @override
  ConsumerState<FarmerSignIn> createState() => _FarmerSignInState();
}

class _FarmerSignInState extends ConsumerState<FarmerSignIn> {
  final _form = GlobalKey<FormState>();
  final _login = TextEditingController();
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
    unawaited(_fillLastLogin());
  }

  Future<void> _fillLastLogin() async {
    final login = await AuthNotifier.loadLastFarmer();
    if (mounted && login != null && _login.text.isEmpty) {
      _login.text = login;
    }
  }

  @override
  void dispose() {
    _login.dispose();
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
          .loginFarmer(farmerLogin(_login.text)!, _password.text);
      TextInput.finishAutofillContext();
      await widget.onSignedIn();
    } catch (e) {
      if (!mounted) return;
      final l10n = context.l10n;
      final status = errorStatus(e);
      setState(() {
        _busy = false;
        _wrong = status == 401 || status == 422;
        if (_wrong) _mistakes++;
        _error = switch (status) {
          401 || 422 => l10n.wrongFarmerLogin,
          403 => l10n.farmerLoginOff,
          429 => l10n.tooManyPinTries,
          _ => userFacingErrorMessage(e),
        };
      });
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  void _forgot() => showShineSheet<void>(
        context: context,
        title: context.l10n.forgotPassword,
        builder: (context) => Text(
          context.l10n.forgotPasswordFarmerHelp,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      );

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
          onForgot: _forgot,
          same: widget.same,
          help: l10n.farmerSignInHelp,
          mistakes: _mistakes,
          wrong: _wrong,
          error: _error,
          fields: [
            TextFormField(
              controller: _login,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.telephoneNumberNational,
              ],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9+ SG-]')),
              ],
              style: text.titleLarge,
              decoration: InputDecoration(
                prefixIcon: FieldIcon(
                    key: widget.same.icon, Icons.phone_android_rounded),
                // Large letters on a small phone: smaller, never cut off.
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child:
                      MorphText(key: widget.same.name, l10n.mobileOrFarmerId),
                ),
                suffixIcon: _Understood(_login),
                suffixIconConstraints: const BoxConstraints(minHeight: 48),
              ),
              onChanged: (typed) {
                _clearError();
                // All ten are in: on to the password without looking for it.
                if (typed.length == 10 && tenDigitMobile(typed) != null) {
                  _passwordFocus.requestFocus();
                }
              },
              onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
              errorBuilder: missingInField,
              validator: (typed) => farmerLogin(typed ?? '') == null
                  ? l10n.enterMobileOrFarmerId
                  : null,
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
              validator: (typed) =>
                  (typed ?? '').isEmpty ? l10n.enterPassword : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Says what the typed number was taken for, so nobody wonders whether the
/// right thing went in the box.
class _Understood extends StatelessWidget {
  const _Understood(this.typed);

  final TextEditingController typed;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: typed,
        builder: (context, value, _) {
          final login = farmerLogin(value.text);
          final (icon, color) = switch (login) {
            null => (null, AppColors.leaf),
            final id when id.startsWith('SG') => (
                Icons.badge_rounded,
                AppColors.chart3,
              ),
            _ => (Icons.phone_android_rounded, AppColors.chart1),
          };
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AnimatedSwitcher(
              duration: AppMotion.quick,
              switchInCurve: AppMotion.easeOut,
              transitionBuilder: (child, shown) => FadeTransition(
                opacity: shown,
                child: ScaleTransition(
                  scale: Tween(begin: 0.8, end: 1.0).animate(shown),
                  child: child,
                ),
              ),
              child: icon == null
                  ? const SizedBox.square(dimension: 32)
                  : _Badge(
                      key: ValueKey(icon), icon: icon, color: color),
            ),
          );
        },
      );
}

/// A white icon on its own colour. Only here: in the app icons are quiet.
class _Badge extends StatelessWidget {
  const _Badge({super.key, required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(
          shape: AppTheme.shape(Corners.of(context, 32 * 0.32)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.18)!, color],
          ),
        ),
        child: SizedBox.square(
          dimension: 32,
          child: Icon(icon, size: 32 * 0.55, color: Colors.white),
        ),
      );
}
