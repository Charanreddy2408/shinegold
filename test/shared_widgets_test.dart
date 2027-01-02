import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_motion.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/utils/land_shape.dart';
import 'package:shine_gold/shared/widgets/plus_menu.dart';
import 'package:shine_gold/shared/widgets/press_scale.dart';
import 'package:shine_gold/shared/widgets/balanced_text.dart';
import 'package:shine_gold/shared/widgets/choice_row.dart';
import 'package:shine_gold/shared/widgets/day_ring.dart';
import 'package:shine_gold/shared/widgets/floating_bar.dart';
import 'package:shine_gold/shared/widgets/shine_bottom_nav.dart';
import 'package:shine_gold/shared/widgets/shine_buttons.dart';
import 'package:shine_gold/shared/widgets/shine_empty_state.dart';
import 'package:shine_gold/shared/widgets/shine_sheet.dart';
import 'package:shine_gold/shared/widgets/shine_toast.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(360, 780),
  double textScale = 1,
  bool reduced = false,
  String locale = 'en',
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      theme: AppTheme.forLocale(Locale(locale)),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduced,
        ),
        child: child!,
      ),
      home: Scaffold(body: child),
    ),
  );
}

/// Width of each laid out line of the only paragraph.
List<double> _lines(WidgetTester tester) {
  final paragraph = tester.renderObject<RenderParagraph>(find.byType(RichText));
  final text = paragraph.text.toPlainText();
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: text.length),
  );
  final rows = <double, double>{};
  for (final box in boxes) {
    rows.update(
      box.top.roundToDouble(),
      (w) => w > box.right ? w : box.right,
      ifAbsent: () => box.right,
    );
  }
  return rows.values.toList();
}

void main() {
  group('BalancedText', () {
    for (final (locale, title) in const [
      ('en', 'Sri Lakshmi Narasimha Organic Turmeric Farm'),
      ('te', 'శ్రీ లక్ష్మీ నరసింహ సేంద్రియ పసుపు వ్యవసాయ క్షేత్రం'),
      ('kn', 'ಶ್ರೀ ಲಕ್ಷ್ಮೀ ನರಸಿಂಹ ಸಾವಯವ ಅರಿಶಿನ ಕೃಷಿ ಕ್ಷೇತ್ರ'),
    ]) {
      for (final width in const [320.0, 360.0, 412.0]) {
        testWidgets('leaves no short last line, $locale at $width',
            (tester) async {
          await _pump(
            tester,
            Padding(
              padding: const EdgeInsets.all(16),
              child: BalancedText(
                title,
                style:
                    AppTheme.forLocale(Locale(locale)).textTheme.headlineMedium,
              ),
            ),
            size: Size(width, 780),
            locale: locale,
          );
          final lines = _lines(tester);
          if (lines.length > 1) {
            expect(lines.last, greaterThan(lines.first * 0.4));
          }
        });
      }
    }

    testWidgets('never breaks a long word', (tester) async {
      await _pump(
        tester,
        SizedBox(
          width: 210,
          child: BalancedText(
            'Aprameyanandagiri Swami',
            style: AppTheme.app.textTheme.headlineMedium,
          ),
        ),
      );
      expect(_lines(tester), hasLength(2));
    });
  });

  double pressed(WidgetTester tester) => tester
      .widget<Transform>(
        find
            .descendant(
              of: find.byType(PressScale),
              matching: find.byType(Transform),
            )
            .first,
      )
      .transform
      .storage
      .first;

  testWidgets('a button dips when pressed and comes back', (tester) async {
    await _pump(
      tester,
      Center(child: ShinePrimaryButton(label: 'Start visit', onPressed: () {})),
    );
    final press = await tester.startGesture(
      tester.getCenter(find.text('Start visit')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(pressed(tester), closeTo(AppMotion.pressScale, 0.003));
    await press.up();
    await tester.pumpAndSettle();
    expect(pressed(tester), 1);
  });

  testWidgets('a button does not move with reduced motion', (tester) async {
    await _pump(
      tester,
      Center(child: ShinePrimaryButton(label: 'Start visit', onPressed: () {})),
      reduced: true,
    );
    final press = await tester.startGesture(
      tester.getCenter(find.text('Start visit')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(pressed(tester), 1);
    await press.up();
  });

  testWidgets('loading keeps the label and the size', (tester) async {
    Widget button(bool loading) => Center(
          child: ShinePrimaryButton(
            label: 'Save',
            isLoading: loading,
            onPressed: () {},
          ),
        );
    await _pump(tester, button(false));
    final before = tester.getSize(find.byType(ShinePrimaryButton));
    await _pump(tester, button(true));
    expect(find.text('Save'), findsOneWidget);
    expect(tester.getSize(find.byType(ShinePrimaryButton)), before);
  });

  group('toast', () {
    Future<void> show(WidgetTester tester, VoidCallback? onUndo) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showShineToast(context, 'Moved', onUndo: onUndo),
            child: const Text('go'),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
    }

    testWidgets('offers Undo, then leaves on its own', (tester) async {
      var undone = false;
      await show(tester, () => undone = true);
      expect(find.text('Undo'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
      expect(undone, isFalse);
    });

    testWidgets('Undo runs once', (tester) async {
      var count = 0;
      await show(tester, () => count++);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(count, 1);
    });
  });

  group('sheet', () {
    Future<void> open(WidgetTester tester) async {
      await _pump(
        tester,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showShineSheet<void>(
              context: context,
              title: 'Filters',
              builder: (_) => const SizedBox(height: 300, child: Text('body')),
            ),
            child: const Text('go'),
          ),
        ),
      );
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
    }

    testWidgets('follows the finger one to one', (tester) async {
      await open(tester);
      final start = tester.getTopLeft(find.text('Filters')).dy;
      final drag = await tester.startGesture(
        tester.getCenter(find.text('Filters')),
      );
      await drag.moveBy(const Offset(0, 30)); // Past the touch slop.
      await tester.pump();
      final from = tester.getTopLeft(find.text('Filters')).dy;
      await drag.moveBy(const Offset(0, 60));
      await tester.pump();
      expect(
        tester.getTopLeft(find.text('Filters')).dy - from,
        moreOrLessEquals(60, epsilon: 1),
      );
      // A short drag, let go at rest, springs back.
      await tester.pump(const Duration(milliseconds: 200));
      await drag.up();
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Filters')).dy,
        moreOrLessEquals(start, epsilon: 1),
      );
    });

    testWidgets('closes on a quick flick', (tester) async {
      await open(tester);
      await tester.fling(find.text('Filters'), const Offset(0, 80), 1500);
      await tester.pumpAndSettle();
      expect(find.text('body'), findsNothing);
    });

    testWidgets('opens and closes fast five times without error',
        (tester) async {
      await open(tester);
      for (var i = 0; i < 5; i++) {
        await tester.tapAt(const Offset(180, 20));
        await tester.pump(const Duration(milliseconds: 40));
        await tester.tap(find.text('go'), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 40));
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the day ring only counts real visits', (tester) async {
    await _pump(
      tester,
      const DayRing(done: 9, total: 4, semanticLabel: '4 of 4'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _pump(
      tester,
      const DayRing(done: 0, total: 0, semanticLabel: 'No farms today'),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a chosen answer takes no more room than before', (tester) async {
    Future<Size> sizeWhen(bool selected) async {
      await _pump(
        tester,
        Center(
          child: ShineChoice(label: 'Cash', selected: selected, onTap: () {}),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getSize(find.byType(ShineChoice));
    }

    expect(await sizeWhen(true), await sizeWhen(false));
  });

  testWidgets('an empty state fits a very short space', (tester) async {
    await _pump(
      tester,
      const SizedBox(
        height: 90,
        child: ShineEmptyState(
          icon: Icons.event_rounded,
          title: 'No harvests on this day',
          subtitle: 'Choose another day in the calendar to see its harvests',
        ),
      ),
      size: const Size(320, 640),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
  });

  for (final (name, size, scale, plus) in const [
    ('small phone, large text', Size(320, 640), 1.3, false),
    ('laptop', Size(1280, 800), 1.0, false),
    ('small phone with a plus', Size(320, 640), 1.3, true),
    ('laptop with a plus', Size(1280, 800), 1.0, true),
  ]) {
    testWidgets('navigation fits: $name', (tester) async {
      final started = <int>[];
      final tabs = <int>[];
      await _pump(
        tester,
        ShineShell(
          onSearch: (_) async {},
          onBackHome: () {},
          currentIndex: 0,
          onTap: tabs.add,
          tabs: const [Text('page')],
          plus: !plus
              ? null
              : () => PlusMenu(
                    add: [
                      for (var i = 0; i < 5; i++)
                        PlusAction(
                          icon: Icons.storefront_rounded,
                          word: 'ఎగ్జిక్యూటివ్ $i',
                          title: 'కొత్త ఆర్డర్ $i',
                          run: () => started.add(i),
                        ),
                    ],
                    open: [
                      for (var i = 5; i < 11; i++)
                        PlusPlace(
                          icon: Icons.agriculture_rounded,
                          title: 'ఆర్డర్‌లు, చెల్లింపులు $i',
                          run: () => started.add(i),
                        ),
                    ],
                  ),
          items: [
            for (final label in [
              'డాష్‌బోర్డ్',
              'ఫారమ్‌లు',
              'సందర్శనలు',
              if (!plus) 'ఆన్‌బోర్డ్',
              'ప్రొఫైల్',
            ])
              ShineNavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
                label: label,
              ),
          ],
        ),
        size: size,
        textScale: scale,
        locale: 'te',
      );
      expect(tester.takeException(), isNull);
      for (final element in find.byType(InkResponse).evaluate()) {
        final target = element.size!;
        expect(target.width, greaterThanOrEqualTo(48));
        expect(target.height, greaterThanOrEqualTo(48));
      }
      if (!plus) return;

      // Back closes the card and starts nothing.
      await tester.tap(find.byType(PlusButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final first = find.text('ఎగ్జిక్యూటివ్ 0');
      for (final element in find.byType(InkResponse).evaluate()) {
        expect(element.size!.width, greaterThanOrEqualTo(48));
        expect(element.size!.height, greaterThanOrEqualTo(48));
      }
      expect(first.hitTestable(), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(first, findsNothing);
      // So does the cross, which lies exactly on the plus.
      final at = tester.getRect(find.byType(PlusButton));
      await tester.tap(find.byType(PlusButton));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(PlusButton)), at);
      await tester.tapAt(at.center);
      await tester.pumpAndSettle();
      expect(first, findsNothing);
      expect(started, isEmpty);

      await tester.tap(find.byType(PlusButton));
      await tester.pumpAndSettle();
      await tester.tap(first);
      await tester.pumpAndSettle();
      expect(started, [0]);
      expect(first, findsNothing);

      // A page further down, and a tap beside the card.
      await tester.tap(find.byType(PlusButton));
      await tester.pumpAndSettle();
      final last = find.text('ఆర్డర్‌లు, చెల్లింపులు 10');
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      await tester.tap(last);
      await tester.pumpAndSettle();
      expect(started, [0, 10]);
      await tester.tap(find.byType(PlusButton));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset(size.width - 2, 2));
      await tester.pumpAndSettle();
      expect(first, findsNothing);
      expect(started, [0, 10]);

      // Caught half way it turns round, and a tab closes it.
      await tester.tap(find.byType(PlusButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.byType(PlusButton));
      await tester.pumpAndSettle();
      expect(first, findsNothing);
      await tester.tap(find.byType(PlusButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.home_outlined).first);
      await tester.pumpAndSettle();
      expect(tabs, [1]);
      expect(first, findsNothing);

      if (size.width > 840) return;
      // Up with the finger, and down again with a flick.
      await tester.timedDragFrom(
        at.center,
        const Offset(0, -400),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      expect(first, findsOneWidget);
      await tester.flingFrom(at.center, const Offset(0, 60), 1200);
      await tester.pumpAndSettle();
      expect(first, findsNothing);
      // The page is free again beside the bar.
      expect(find.text('page').hitTestable(), findsOneWidget);
    });
  }

  group('the page behind the floating bar', () {
    const names = ['Home', 'Farms', 'History', 'Profile'];
    final tapped = <int>[];

    /// A list longer than the screen, on a phone with a bar of its own. Says
    /// where the shell's bar is.
    Future<Rect> pump(WidgetTester tester) async {
      tapped.clear();
      tester.view
        ..physicalSize = const Size(360, 780)
        ..devicePixelRatio = 1
        ..padding = const FakeViewPadding(bottom: 24)
        ..viewPadding = const FakeViewPadding(bottom: 24);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.forLocale(const Locale('en')),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ShineShell(
            currentIndex: 0,
            onTap: (_) {},
            onBackHome: () {},
            plus: () => const PlusMenu(add: [], open: []),
            items: [
              for (final name in names)
                ShineNavItem(
                  icon: Icons.eco_outlined,
                  activeIcon: Icons.eco_rounded,
                  label: name,
                ),
            ],
            tabs: [
              CustomScrollView(
                slivers: [
                  SliverList.builder(
                    itemCount: 20,
                    itemBuilder: (_, i) => InkWell(
                      key: ValueKey(i),
                      onTap: () => tapped.add(i),
                      child: const SizedBox(height: 72),
                    ),
                  ),
                  const SliverToBoxAdapter(child: BarSpace()),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bar = tester.getRect(find.byType(PlusButton));
      expect(bar.bottom, 780 - 24 - 8);
      return bar;
    }

    testWidgets('every tab has its name under its icon', (tester) async {
      final bar = await pump(tester);
      for (final (i, name) in names.indexed) {
        final word = find.text(name);
        final icon =
            find.byIcon(i == 0 ? Icons.eco_rounded : Icons.eco_outlined);
        final above = tester.getRect(i == 0 ? icon : icon.at(i - 1));
        final at = tester.getRect(word);
        expect(at.top, greaterThanOrEqualTo(above.bottom));
        expect(at.bottom, lessThan(bar.bottom));
        expect(at.center.dx, closeTo(above.center.dx, 0.5));
        for (final fade in tester.widgetList<FadeTransition>(
          find.ancestor(of: word, matching: find.byType(FadeTransition)),
        )) {
          expect(fade.opacity.value, 1, reason: '$name cannot be seen');
        }
      }
    });

    testWidgets('it fades into its own colour and is never blurred',
        (tester) async {
      final bar = await pump(tester);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        tester.getRect(find.byType(BarFade)),
        Rect.fromLTRB(0, bar.top - 32, 360, 780),
      );
      // A tap goes through the fade, and nowhere beside the bar, where the
      // page cannot be seen.
      await tester.tapAt(Offset(180, bar.top - 4));
      expect(tapped, hasLength(1));
      await tester.tapAt(bar.centerLeft - const Offset(4, 0));
      await tester.tapAt(const Offset(4, 740));
      await tester.tapAt(const Offset(180, 776));
      expect(tapped, hasLength(1));
    });

    testWidgets('its last row and a message stay clear', (tester) async {
      final bar = await pump(tester);
      final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
      list.position.jumpTo(list.position.maxScrollExtent);
      await tester.pumpAndSettle();
      final last = find.byKey(const ValueKey(19));
      expect(tester.getRect(last).bottom, bar.top - 24);

      showShineToast(tester.element(last), 'Saved');
      await tester.pumpAndSettle();
      final message = find.descendant(
        of: find.byType(SnackBar),
        matching: find.byType(Material),
      );
      expect(
        tester.getRect(message.first).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(BarFade)).top),
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });
  });

  group('boundary', () {
    const square = {
      'type': 'Polygon',
      'coordinates': [
        [
          [78.0, 17.0],
          [78.1, 17.0],
          [78.1, 17.1],
          [78.0, 17.1],
          [78.0, 17.0],
        ],
      ],
    };

    test('reads corners and drops the repeated last one', () {
      expect(boundaryFromGeoJson(square), hasLength(4));
      expect(boundaryFromGeoJson(square).first, (17.0, 78.0));
      expect(
        boundaryFromGeoJson({'type': 'Feature', 'geometry': square}),
        hasLength(4),
      );
    });

    test('returns nothing for missing or broken data', () {
      for (final bad in [
        null,
        'x',
        <String, dynamic>{},
        {
          'type': 'Point',
          'coordinates': [78, 17]
        },
        {'type': 'Polygon', 'coordinates': <Object>[]},
        {
          'type': 'Polygon',
          'coordinates': [
            [
              [78, 17],
              [78, null],
            ],
          ],
        },
      ]) {
        expect(boundaryFromGeoJson(bad), isEmpty);
      }
    });

    test('fits inside the box at true proportions', () {
      final path = landPath(
        boundaryFromGeoJson(square),
        const Size(100, 100),
        10,
      );
      final bounds = path.getBounds();
      expect(bounds.left, greaterThanOrEqualTo(9.9));
      expect(bounds.right, lessThanOrEqualTo(90.1));
      expect(bounds.height, closeTo(80, 0.1));
      expect(bounds.width, lessThan(bounds.height));
    });
  });
}
