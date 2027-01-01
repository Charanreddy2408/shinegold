import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/features/auth/entry_scene.dart';
import 'package:shine_gold/features/auth/login_screen.dart';
import 'package:shine_gold/features/auth/role_picker.dart';
import 'package:shine_gold/features/language/language_selection_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/widgets/nudge.dart';
import 'package:shine_gold/shared/widgets/shine_buttons.dart';

/// The pages before the app itself, on the phones people have: who signs in is
/// chosen by a face, the button stands right under the fields, and everything
/// the form does not need is field.

const _small = Size(360, 640);
const _usual = Size(360, 800);
const _large = Size(412, 860);

Future<void> _open(
  WidgetTester tester,
  Widget page, {
  Size size = _usual,
  String language = 'en',
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final locale = Locale(language);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      child: MaterialApp(
        theme: AppTheme.forLocale(locale),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: page,
      ),
    ),
  );
  await _rest(tester);
}

/// Until the sheet, the people and every spring have come to rest.
Future<void> _rest(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _type(WidgetTester tester, double keyboard) async {
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  await _rest(tester);
}

Rect _card(WidgetTester tester) => tester.getRect(find.byType(Nudge));
Rect _button(WidgetTester tester) =>
    tester.getRect(find.byType(ShinePrimaryButton));

AppLocalizations _words(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(EntryScene)));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final language in const ['en', 'te', 'kn']) {
    testWidgets('no gap between the fields and the button in $language',
        (tester) async {
      for (final size in const [_small, _usual, _large, Size(430, 932)]) {
        for (final scale in const [1.0, 1.3]) {
          await _open(
            tester,
            const LoginScreen(),
            size: size,
            language: language,
            scale: scale,
          );
          final why = '$size at $scale';
          final gap = _button(tester).top - _card(tester).bottom;
          expect(gap, inInclusiveRange(0, 24), reason: why);
          // And none under the last line either.
          final last = tester.getRect(
            find.widgetWithText(TextButton, _words(tester).forgotPassword),
          );
          expect(size.height - last.bottom, lessThanOrEqualTo(8), reason: why);
        }
      }
    });
  }

  testWidgets('a farmer and a colleague are chosen by their picture',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, const LoginScreen());
    final l10n = _words(tester);

    Matcher person(String name, {required bool chosen}) => isSemantics(
          label: name,
          isButton: true,
          hasSelectedState: true,
          isSelected: chosen,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        );
    SemanticsNode node(String name) => tester.getSemantics(find.text(name));

    final pictures = [
      for (final image in tester.widgetList<Image>(
        find.descendant(
          of: find.byType(RolePicker),
          matching: find.byType(Image),
        ),
      ))
        (image.image as AssetImage).assetName,
    ];
    expect(pictures, [
      'assets/people/farmer.webp',
      'assets/people/executive.webp',
    ]);

    // A new phone starts with the farmer.
    expect(node(l10n.farmer), person(l10n.farmer, chosen: true));
    expect(
        node(l10n.shineGoldStaff), person(l10n.shineGoldStaff, chosen: false));
    expect(find.text(l10n.mobileOrFarmerId), findsOneWidget);

    await tester.tap(find.text(l10n.shineGoldStaff));
    await _rest(tester);
    expect(node(l10n.farmer), person(l10n.farmer, chosen: false));
    expect(
        node(l10n.shineGoldStaff), person(l10n.shineGoldStaff, chosen: true));
    expect(find.text(l10n.employeeId), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('both pictures are there and small enough for a slow phone',
      (_) async {
    for (final who in const ['farmer', 'executive']) {
      final file = File('assets/people/$who.webp');
      expect(file.existsSync(), isTrue, reason: who);
      expect(file.lengthSync(), lessThan(70 * 1024), reason: who);
    }
  });

  testWidgets('people step aside for the keyboard and are back at once',
      (tester) async {
    await _open(tester, const LoginScreen(), size: _small);
    final l10n = _words(tester);
    final people = find.descendant(
      of: find.byType(RolePicker, skipOffstage: false),
      matching: find.byType(Image, skipOffstage: false),
      skipOffstage: false,
    );
    final before = tester.element(people.first);
    final place = tester.getRect(people.first);

    await _type(tester, 300);
    expect(find.text(l10n.farmer), findsNothing);
    expect(find.text(l10n.forgotPassword).hitTestable(), findsNothing);
    // What is needed to type is all there, above the keyboard.
    expect(_card(tester).top, greaterThanOrEqualTo(0));
    expect(_button(tester).top, greaterThanOrEqualTo(_card(tester).bottom));
    expect(_button(tester).bottom, lessThanOrEqualTo(_small.height - 300));

    await _type(tester, 0);
    // The same two people, who do not make their entrance a second time.
    expect(tester.element(people.first), same(before));
    expect(tester.getRect(people.first), place);
  });

  testWidgets('with room to spare people stay while somebody types',
      (tester) async {
    await _open(tester, const LoginScreen(), size: const Size(412, 915));
    await _type(tester, 300);
    expect(find.text(_words(tester).farmer).hitTestable(), findsOneWidget);
    expect(_button(tester).top, greaterThanOrEqualTo(_card(tester).bottom));
  });

  testWidgets('a field that says what is missing leaves the button alone',
      (tester) async {
    await _open(tester, const LoginScreen(), size: _large);
    final place = _button(tester);
    await tester.tap(find.text(_words(tester).signIn));
    var height = _card(tester).height;
    for (var ms = 0; ms < 500; ms += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(_button(tester).top, place.top);
      // It opens, it does not jump.
      final now = _card(tester).height;
      expect(now - height, inInclusiveRange(0, 24));
      height = now;
    }
    expect(find.text(_words(tester).enterPassword), findsOneWidget);
  });

  testWidgets('a phone held sideways can be used too', (tester) async {
    await _open(tester, const LoginScreen(), size: const Size(740, 360));
    expect(find.text('తెలుగు').hitTestable(), findsOneWidget);
    expect(find.text(_words(tester).farmer).hitTestable(), findsOneWidget);
    expect(_button(tester).bottom, lessThanOrEqualTo(360));
  });

  testWidgets('the choice of language fits every phone', (tester) async {
    for (final language in const ['en', 'te', 'kn']) {
      for (final size in const [_small, _large]) {
        await _open(
          tester,
          const LanguageSelectionScreen(),
          size: size,
          language: language,
          scale: 1.3,
        );
        expect(_button(tester).bottom, lessThanOrEqualTo(size.height));
        expect(size.height - _button(tester).bottom, lessThanOrEqualTo(24));
      }
    }
  });

  test('the sky before the app is gold at any hour', () {
    for (final file in const [
      'lib/shared/widgets/meadow.dart',
      'lib/shared/widgets/field_glass.dart',
      'lib/features/auth/entry_scene.dart',
      'lib/features/welcome/welcome_screen.dart',
    ]) {
      final code = File(file).readAsStringSync();
      expect(code.contains('SkyMoment.now'), isFalse, reason: file);
      expect(code.contains('DateTime.now'), isFalse, reason: file);
    }
  });
}
