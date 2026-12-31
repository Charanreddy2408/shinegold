import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../providers/locale_provider.dart';
import '../utils/l10n_ext.dart';
import 'shine_sheet.dart';

/// Changes the language of the app from anywhere. The first choice after
/// signing in is made on `LanguageSelectionScreen`.
///
/// Takes no [WidgetRef]: menus close before they open this, and their ref is
/// dead by the time somebody taps a language.
Future<void> showLanguagePicker(BuildContext context) => showShineSheetBody(
      context: context,
      builder: (context) => ShineSheetBody(
        title: context.l10n.chooseLanguage,
        child: const LanguageList(),
      ),
    );

/// The three languages, each in its own letters, so everyone can find theirs
/// whatever the app is showing. The app changes as soon as one is tapped.
class LanguageList extends ConsumerWidget {
  const LanguageList({super.key});

  static String nameOf(Locale locale) => switch (locale.languageCode) {
        'te' => 'తెలుగు',
        'kn' => 'ಕನ್ನಡ',
        _ => 'English',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        for (final locale in supportedAppLocales)
          _Language(
            locale: locale,
            selected: locale.languageCode == current,
            onTap: () => ref.read(localeProvider.notifier).setLocale(locale),
          ),
      ],
    );
  }
}

class _Language extends StatelessWidget {
  const _Language({
    required this.locale,
    required this.selected,
    required this.onTap,
  });

  final Locale locale;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          color: selected ? AppColors.sunSoft : AppColors.surfaceCard,
          shape: AppTheme.shape(
            AppSpacing.radiusMd,
            side: BorderSide(
              color: selected ? AppColors.sunDeep : AppColors.field,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            // The same height in every script, so nothing moves under the
            // finger while trying them out.
            child: SizedBox(
              height: MediaQuery.textScalerOf(context).scale(64),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        LanguageList.nameOf(locale),
                        locale: locale,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              height: 1.4,
                            ),
                      ),
                    ),
                    if (selected)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.leaf,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
