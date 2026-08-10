import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../providers/locale_provider.dart';

/// In-app language picker for English / Telugu / Kannada, reached from the
/// admin menu and both profile screens. The first-run choice lives in
/// `LanguageSelectionScreen` instead.
///
/// Deliberately takes no [WidgetRef]: the admin menu opens this from a bottom
/// sheet that pops itself first, and a ref handed over from that sheet is dead
/// by the time anyone taps a language ("Cannot use ref after the widget was
/// disposed"), which silently swallowed every selection. The [Consumer] below
/// gets a live ref from the dialog's own element, and watching the locale
/// there is what moves the tick.
Future<void> showLanguagePicker(
  BuildContext context, {
  bool barrierDismissible = true,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) {
      return Consumer(
        builder: (context, ref, _) {
          // Re-resolved on every rebuild so the dialog itself switches
          // language the moment a new one is picked.
          final l10n = AppLocalizations.of(context);
          final current = ref.watch(localeProvider);
          final theme = Theme.of(context);
          final media = MediaQuery.of(context);

          // An AlertDialog sizes itself to whatever its text happens to
          // measure, and every string in here is translated — so the box
          // changed shape under the user's finger as they tried the options.
          // Pin the width, and reserve the tallest each line of text gets in
          // any language, so only the tick moves.
          //
          // 128 = the dialog's own inset padding (40 a side) plus its content
          // padding (24 a side), so this never overflows on a small screen.
          final width = math.min(300.0, media.size.width - 128);
          final titleStyle = theme.textTheme.headlineSmall;
          final hintStyle = theme.textTheme.bodyMedium;
          final titleHeight = _tallestInAnyLanguage(
            (l) => l.chooseLanguage,
            style: titleStyle,
            width: width,
            textScaler: media.textScaler,
          );
          final hintHeight = _tallestInAnyLanguage(
            (l) => l.chooseLanguageSubtitle,
            style: hintStyle,
            width: width,
            textScaler: media.textScaler,
          );

          void select(Locale locale) {
            ref.read(localeProvider.notifier).setLocale(locale);
          }

          return AlertDialog(
            // A small phone at the app's 1.3x text cap leaves the three rows
            // a couple of pixels short of fitting; without this they overflow
            // with the striped bar instead of scrolling.
            scrollable: true,
            title: SizedBox(
              width: width,
              height: titleHeight,
              child: Text(l10n.chooseLanguage, style: titleStyle),
            ),
            content: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: hintHeight,
                    child: Text(
                      l10n.chooseLanguageSubtitle,
                      style: hintStyle,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _LanguageOption(
                    label: l10n.english,
                    selected: current.languageCode == 'en',
                    onTap: () => select(const Locale('en')),
                  ),
                  _LanguageOption(
                    label: l10n.telugu,
                    selected: current.languageCode == 'te',
                    onTap: () => select(const Locale('te')),
                  ),
                  _LanguageOption(
                    label: l10n.kannada,
                    selected: current.languageCode == 'kn',
                    onTap: () => select(const Locale('kn')),
                  ),
                ],
              ),
            ),
            actions: [
              // Pinned too: "Continue" is a different length in every language
              // and would otherwise set the dialog's width on its own.
              SizedBox(
                width: width,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n.continueLabel),
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

/// Height of the tallest translation of [pick], laid out at [width].
///
/// Reserving this rather than the current language's height is what keeps the
/// dialog one size: a string that wraps to two lines in Kannada and one in
/// English no longer moves everything below it.
double _tallestInAnyLanguage(
  String Function(AppLocalizations) pick, {
  required TextStyle? style,
  required double width,
  required TextScaler textScaler,
}) {
  var tallest = 0.0;
  for (final locale in supportedAppLocales) {
    final painter = TextPainter(
      text: TextSpan(text: pick(lookupAppLocalizations(locale)), style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout(maxWidth: width);
    tallest = math.max(tallest, painter.height);
    painter.dispose();
  }
  return tallest;
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: selected
          ? Icon(
              Icons.check_circle,
              color: Theme.of(context).colorScheme.primary,
            )
          : const Icon(Icons.circle_outlined),
      onTap: onTap,
    );
  }
}
