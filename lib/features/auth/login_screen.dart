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
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/glide.dart';
import '../../shared/widgets/language_picker.dart';
import '../../shared/widgets/sky_tabs.dart';
import 'entry_scene.dart';
import 'farmer_sign_in.dart';
import 'sign_in_body.dart';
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
  final _same = SameWords();

  @override
  void initState() {
    super.initState();
    unawaited(_recall());
  }

  Future<void> _recall() async {
    final farmer = await AuthNotifier.loadLastFarmer() != null ||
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
    return EntryScene(
      below: SkyTabs<Locale>(
        values: supportedAppLocales,
        selected: ref.watch(localeProvider),
        label: LanguageList.nameOf,
        localeOf: (locale) => locale,
        quiet: true,
        onSelected: _setLanguage,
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
              true => FarmerSignIn(same: _same, onSignedIn: _enter),
              false => StaffSignIn(same: _same, onSignedIn: _enter),
              null => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }
}

/// Farmer or staff: one track, with the gold pill on the chosen half.
class _WhoSwitch extends StatelessWidget {
  const _WhoSwitch({required this.isFarmer, required this.onChanged});

  final bool? isFarmer;
  final ValueChanged<bool> onChanged;

  static const _inset = AppSpacing.xs;

  /// It stands in the corner of the sheet.
  static final _radius = AppSpacing.inner(AppSpacing.radiusXl, AppSpacing.lg);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: const Color(0x8CFFFFFF),
        shape: AppTheme.shape(
          _radius,
          side: const BorderSide(color: Color(0xB3FFFFFF)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(_inset),
        child: Glide(
          count: 2,
          radius: AppSpacing.inner(_radius, _inset),
          index: switch (isFarmer) { null => -1, true => 0, false => 1 },
          builder: (context, keys) => IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, farmer) in const [true, false].indexed)
                  Expanded(
                    key: keys[i],
                    child: Semantics(
                      button: true,
                      selected: isFarmer == farmer,
                      inMutuallyExclusiveGroup: true,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          customBorder: AppTheme.shape(
                            AppSpacing.inner(_radius, _inset),
                          ),
                          onTap: () => onChanged(farmer),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                spacing: AppSpacing.sm,
                                children: [
                                  Icon(
                                    farmer
                                        ? Icons.agriculture_rounded
                                        : Icons.badge_rounded,
                                    size: 20,
                                    color: isFarmer == farmer
                                        ? AppColors.ink
                                        : AppColors.textMuted,
                                  ),
                                  Flexible(
                                    child: Text(
                                      farmer
                                          ? l10n.farmer
                                          : l10n.shineGoldStaff,
                                      textAlign: TextAlign.center,
                                      // Keeps the icon beside two lines.
                                      textWidthBasis:
                                          TextWidthBasis.longestLine,
                                      style: text.labelLarge?.copyWith(
                                        color: isFarmer == farmer
                                            ? AppColors.ink
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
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
      ),
    );
  }
}
