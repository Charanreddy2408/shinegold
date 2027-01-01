import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/features/auth/welcome_word.dart';
import 'package:shine_gold/l10n/app_localizations.dart';

void main() {
  // The greeting's font holds only these letters. If the word changes, cut the
  // font again (see pubspec.yaml) and then change it here.
  const words = {'en': 'Welcome', 'te': 'స్వాగతం', 'kn': 'ಸ್ವಾಗತ'};

  for (final MapEntry(key: language, value: word) in words.entries) {
    testWidgets('greets in $language with letters the font has',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: Center(child: WelcomeWord())),
        ),
      );
      await tester.pump();
      expect(find.byType(ShaderMask), findsOneWidget);
      await tester.pumpAndSettle();
      // Written: nothing left to paint each frame.
      expect(find.byType(ShaderMask), findsNothing);
      expect(find.text(word), findsOneWidget);
      // The layout of the page counts on it, in every script.
      expect(
        tester.getSize(find.byType(WelcomeWord)).height,
        moreOrLessEquals(WelcomeWord.height, epsilon: 1),
      );
    });
  }
}
