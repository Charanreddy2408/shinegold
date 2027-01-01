import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/motion/drawn_check.dart';
import '../../shared/motion/rise.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/widgets/glide.dart';
import '../../shared/widgets/language_picker.dart';
import '../../shared/widgets/press_scale.dart';
import '../auth/welcome_word.dart';

/// The first choice of a language. Each row greets in its own hand-drawn
/// letters. The gold pill slides to the chosen one, its letter turns into a
/// tick, and its greeting is written again.
class LanguageRows extends ConsumerWidget {
  const LanguageRows({super.key});

  static const _inset = AppSpacing.xs;

  /// It stands in the corner of the sheet.
  static final _radius = AppSpacing.inner(AppSpacing.radiusXl, AppSpacing.lg);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider).languageCode;
    const locales = supportedAppLocales;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: AppColors.surfaceCard,
        shape: AppTheme.shape(_radius),
        shadows: AppColors.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(_inset),
        child: Glide(
          count: locales.length,
          index: locales.indexWhere((l) => l.languageCode == current),
          radius: AppSpacing.inner(_radius, _inset),
          builder: (context, keys) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.xs,
            children: [
              for (final (i, locale) in locales.indexed)
                KeyedSubtree(
                  key: keys[i],
                  child: Rise(
                    index: i + 1,
                    child: _Row(
                      locale: locale,
                      chosen: locale.languageCode == current,
                      onTap: () =>
                          ref.read(localeProvider.notifier).setLocale(locale),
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

class _Row extends StatelessWidget {
  const _Row({
    required this.locale,
    required this.chosen,
    required this.onTap,
  });

  final Locale locale;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final greeting = Text(
      lookupAppLocalizations(locale).welcome,
      locale: locale,
      maxLines: 1,
      style: AppTypography.greeting.copyWith(fontSize: 24),
    );
    return Semantics(
      button: true,
      selected: chosen,
      inMutuallyExclusiveGroup: true,
      child: PressScale(
        builder: (_, states) => Material(
          type: MaterialType.transparency,
          child: InkWell(
            statesController: states,
            customBorder: AppTheme.shape(
              AppSpacing.inner(LanguageRows._radius, LanguageRows._inset),
            ),
            onTap: onTap,
            // The same height in every script, so nothing moves under the
            // finger while trying them out.
            child: SizedBox(
              height: MediaQuery.textScalerOf(context).scale(76),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  spacing: AppSpacing.lg,
                  children: [
                    _Badge(locale: locale, chosen: chosen),
                    Text(
                      LanguageList.nameOf(locale),
                      locale: locale,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(height: 1.4, letterSpacing: 0),
                    ),
                    Expanded(
                      // The name already says which language this is.
                      child: ExcludeSemantics(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Padding(
                            // Some letters reach past their line.
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: 8,
                            ),
                            child: chosen ? Written(child: greeting) : greeting,
                          ),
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
    );
  }
}

/// The first letter of the script, or a tick on the chosen one.
class _Badge extends StatelessWidget {
  const _Badge({required this.locale, required this.chosen});

  static const _size = 44.0;

  final Locale locale;
  final bool chosen;

  @override
  Widget build(BuildContext context) {
    final (letter, color) = switch (locale.languageCode) {
      'te' => ('అ', AppColors.chart4),
      'kn' => ('ಅ', AppColors.chart5),
      _ => ('A', AppColors.chart3),
    };
    if (chosen) return const DrawnCheck(size: _size);
    return ExcludeSemantics(
      child: Container(
        width: _size,
        height: _size,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          shape: AppTheme.shape(
            AppSpacing.inner(
              AppSpacing.inner(LanguageRows._radius, LanguageRows._inset),
              AppSpacing.lg,
              own: AppSpacing.radiusMd,
            ),
          ),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(color, Colors.white, 0.18)!, color],
          ),
        ),
        child: Text(
          letter,
          locale: locale,
          textScaler: TextScaler.noScaling,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(height: 1.3, color: Colors.white),
        ),
      ),
    );
  }
}
