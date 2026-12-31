import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/choice_row.dart';
import '../../shared/widgets/language_picker.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_logo.dart';
import '../../shared/widgets/ux_components.dart';
import '../account/new_password_fields.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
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
      final languageChosen = await LocaleNotifier.isLanguagePromptDone();
      if (!mounted) return;
      context.go(
        !languageChosen
            ? AppRoutes.languageSetup
            : ref.read(userRoleProvider) == UserRole.superAdmin
                ? AppRoutes.admin
                : AppRoutes.executive,
      );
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

  Future<void> _setLanguage(Locale locale) async {
    await ref.read(localeProvider.notifier).setLocale(locale);
    // Chosen here, so there is no need to ask again after signing in.
    await LocaleNotifier.markLanguagePromptDone();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Form(
                      key: _form,
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.lg,
                          children: [
                            const Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Hero(tag: ShineLogo, child: ShineLogo(size: 104)),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: BalancedText(
                                    l10n.signInToShineGold,
                                    style: text.displaySmall,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  l10n.useEmployeeCredentials,
                                  style: text.bodyMedium,
                                ),
                              ],
                            ),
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
                              onFieldSubmitted: (_) =>
                                  _passwordFocus.requestFocus(),
                              validator: (id) => (id ?? '').trim().isEmpty
                                  ? l10n.enterEmployeeId
                                  : null,
                            ),
                            PasswordField(
                              controller: _password,
                              focusNode: _passwordFocus,
                              label: l10n.password,
                              hint: AutofillHints.password,
                              onChanged: (_) => _clearError(),
                              onSubmitted: _signIn,
                              validator: (password) => (password ?? '').isEmpty
                                  ? l10n.enterPassword
                                  : null,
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
                                onPressed: _busy
                                    ? null
                                    : () =>
                                        context.push(AppRoutes.forgotPassword),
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
                    ),
                  ),
                ),
                // Always in sight, for whoever cannot read the screen above.
                DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.hairline)),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ChoiceRow<Locale>(
                        values: supportedAppLocales,
                        selected: ref.watch(localeProvider),
                        label: LanguageList.nameOf,
                        onSelected: _setLanguage,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
