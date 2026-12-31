import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/choice_row.dart';
import '../../shared/widgets/language_picker.dart';
import '../../shared/widgets/shine_logo.dart';
import 'farmer_sign_in.dart';
import 'staff_sign_in.dart';

/// Farmers and staff sign in here, each in their own way. The phone remembers
/// which one used it last, and starts with the farmer on a new phone.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  /// Null for the moment it takes to read who was here last.
  bool? _isFarmer;

  @override
  void initState() {
    super.initState();
    unawaited(_recall());
  }

  Future<void> _recall() async {
    final farmer = await AuthNotifier.loadLastFarmerMobile() != null ||
        await AuthNotifier.loadLastEmployeeId() == null;
    if (mounted) setState(() => _isFarmer ??= farmer);
  }

  Future<void> _enter() async {
    final languageChosen = await LocaleNotifier.isLanguagePromptDone();
    if (!mounted) return;
    context.go(
      languageChosen
          ? AppRoutes.homeFor(ref.read(userRoleProvider))
          : AppRoutes.languageSetup,
    );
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.lg,
                      children: [
                        const Align(
                          alignment: AlignmentDirectional.centerStart,
                          child:
                              Hero(tag: ShineLogo, child: ShineLogo(size: 104)),
                        ),
                        Semantics(
                          header: true,
                          child: BalancedText(
                            l10n.signInToShineGold,
                            style: text.displaySmall,
                          ),
                        ),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpacing.sm,
                            children: [
                              for (final farmer in const [true, false])
                                Expanded(
                                  child: ShineChoice(
                                    label: farmer
                                        ? l10n.farmer
                                        : l10n.shineGoldStaff,
                                    selected: _isFarmer == farmer,
                                    onTap: () =>
                                        setState(() => _isFarmer = farmer),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (_isFarmer == true)
                          FarmerSignIn(onSignedIn: _enter)
                        else if (_isFarmer == false)
                          StaffSignIn(onSignedIn: _enter),
                      ],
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
