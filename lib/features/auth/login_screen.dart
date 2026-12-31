import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/utils/cramped.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/language_picker.dart';
import '../../shared/widgets/night_tabs.dart';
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
    final media = MediaQuery.of(context);
    // With the keyboard open, or on a small phone, the form needs the room
    // more than the logo does.
    final typing = media.viewInsets.bottom > 0;
    final roomy = !typing && media.size.height >= 760 && !isCramped(context);
    return Scaffold(
      body: AppBackground(
        maxWidth: 440,
        header: _Top(
          big: roomy,
          languages: typing
              ? null
              : NightTabs<Locale>(
                  values: supportedAppLocales,
                  selected: ref.watch(localeProvider),
                  label: LanguageList.nameOf,
                  localeOf: (locale) => locale,
                  quiet: true,
                  onSelected: _setLanguage,
                ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                0,
              ),
              child: _WhoSwitch(
                isFarmer: _isFarmer,
                onChanged: (farmer) => setState(() => _isFarmer = farmer),
              ),
            ),
            Expanded(
              child: switch (_isFarmer) {
                true => FarmerSignIn(onSignedIn: _enter),
                false => StaffSignIn(onSignedIn: _enter),
                null => const SizedBox.shrink(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// The logo, what this page is for, and the languages where nobody can miss
/// them.
class _Top extends StatelessWidget {
  const _Top({required this.big, required this.languages});

  final bool big;
  final Widget? languages;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final logo = Hero(tag: ShineLogo, child: ShineLogo(size: big ? 112 : 56));
    final title = Semantics(
      header: true,
      child: BalancedText(
        context.l10n.signInToShineGold,
        maxLines: 2,
        style: big ? text.displaySmall : text.headlineSmall,
      ),
    );
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(
          top: big ? AppSpacing.xl : AppSpacing.md,
          bottom: AppSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: big ? AppSpacing.md : AppSpacing.xs,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: big
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpacing.lg,
                      children: [logo, title],
                    )
                  : Row(
                      spacing: AppSpacing.md,
                      children: [logo, Expanded(child: title)],
                    ),
            ),
            if (languages != null) languages!,
          ],
        ),
      ),
    );
  }
}

/// Farmer or staff: one track, with the chosen half raised.
class _WhoSwitch extends StatelessWidget {
  const _WhoSwitch({required this.isFarmer, required this.onChanged});

  final bool? isFarmer;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: AppColors.surfaceSunken,
        shape: AppTheme.shape(AppSpacing.radiusMd + 4),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final farmer in const [true, false])
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: isFarmer == farmer,
                    inMutuallyExclusiveGroup: true,
                    child: Material(
                      color: isFarmer == farmer
                          ? AppColors.leaf
                          : Colors.transparent,
                      shape: AppTheme.shape(AppSpacing.radiusMd),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => onChanged(farmer),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              child: Text(
                                farmer ? l10n.farmer : l10n.shineGoldStaff,
                                textAlign: TextAlign.center,
                                style: text.labelLarge?.copyWith(
                                  color: isFarmer == farmer
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
