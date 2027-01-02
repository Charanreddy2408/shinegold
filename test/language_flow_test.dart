import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/features/language/language_selection_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/locale_provider.dart';
import 'package:shine_gold/shared/widgets/language_picker.dart';

Widget _app(Widget home, {ThemeData? theme}) {
  return ProviderScope(
    child: MaterialApp(
      theme: theme,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: supportedAppLocales,
      home: home,
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('picking a language in the dialog updates the app locale',
      (tester) async {
    late WidgetRef capturedRef;
    await tester.pumpWidget(
      _app(
        Consumer(
          builder: (context, ref, _) {
            capturedRef = ref;
            return Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showLanguagePicker(context),
                  child: const Text('open'),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('తెలుగు'));
    await tester.pumpAndSettle();

    expect(capturedRef.read(localeProvider).languageCode, 'te');
  });

  testWidgets(
    'the pinned-size dialog survives a small screen at max text scale',
    (tester) async {
      // The dialog reserves fixed width and height so switching language
      // cannot resize it. Those fixed boxes are what could clip or overflow,
      // so exercise the worst case: smallest screen, largest scale the app
      // allows, every language. (Whether the box is *identical* per language
      // can only be seen on a device — the test font gives every glyph the
      // same width, so no widget test can measure that.)
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        _app(
          Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showLanguagePicker(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      for (final language in const ['తెలుగు', 'ಕನ್ನಡ', 'English']) {
        await tester.tap(find.text(language));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$language overflowed');
        expect(find.text(language), findsOneWidget);
      }
    },
  );

  testWidgets('the first choice fits a small phone and can be changed',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      _app(
        const LanguageSelectionScreen(),
        theme: AppTheme.forLocale(const Locale('te')),
      ),
    );
    await tester.pump(const Duration(seconds: 2));

    final container = ProviderScope.containerOf(
      tester.element(find.byType(LanguageSelectionScreen)),
    );
    for (final (name, code) in const [
      ('తెలుగు', 'te'),
      ('ಕನ್ನಡ', 'kn'),
      ('English', 'en'),
    ]) {
      await tester.ensureVisible(find.text(name));
      await tester.pump();
      await tester.tap(find.text(name));
      await tester.pump(const Duration(seconds: 2));
      expect(container.read(localeProvider).languageCode, code);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('language prompt is re-armed only by a deliberate logout',
      (tester) async {
    expect(await LocaleNotifier.isLanguagePromptDone(), isFalse);

    await LocaleNotifier.markLanguagePromptDone();
    expect(await LocaleNotifier.isLanguagePromptDone(), isTrue);
    expect(LocaleNotifier.languagePromptDoneCached, isTrue);

    await LocaleNotifier.resetLanguagePrompt();
    expect(await LocaleNotifier.isLanguagePromptDone(), isFalse);
    expect(LocaleNotifier.languagePromptDoneCached, isFalse);
  });
}
