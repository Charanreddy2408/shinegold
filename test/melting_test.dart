import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_colors.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/motion/dissolve.dart';
import 'package:shine_gold/shared/motion/morph_text.dart';
import 'package:shine_gold/shared/motion/skeleton_reveal.dart';
import 'package:shine_gold/shared/widgets/animated_loading.dart';
import 'package:shine_gold/shared/widgets/saved_page.dart';
import 'package:shine_gold/shared/widgets/shine_buttons.dart';
import 'package:shine_gold/shared/widgets/shine_empty_state.dart';
import 'package:shine_gold/shared/widgets/sun_loader.dart';

Future<void> _pump(WidgetTester tester, Widget child, {bool reduced = false}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forLocale(const Locale('en')),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(body: child),
        ),
      ),
    );

const _ms = Duration(milliseconds: 1);

void main() {
  group('a button at work', () {
    Widget button(bool busy) =>
        ShinePrimaryButton(label: 'Save', isLoading: busy, onPressed: () {});

    /// Every colour the button has on its face.
    Set<Color> face(WidgetTester tester) => {
          for (final box in tester.widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(FilledButton),
              matching: find.byType(DecoratedBox),
            ),
          ))
            if (box.decoration case ShapeDecoration(:final gradient?))
              ...gradient.colors,
        };

    testWidgets('stays gold from the first frame to the last', (tester) async {
      await _pump(tester, button(false));
      for (final busy in [true, false]) {
        await _pump(tester, button(busy));
        for (var i = 0; i < 40; i++) {
          await tester.pump(_ms * 16);
          expect(face(tester), AppColors.sunGradient.colors.toSet());
        }
      }
    });

    testWidgets('shows the sun only when it takes a while', (tester) async {
      await _pump(tester, button(false));
      await _pump(tester, button(true));
      await tester.pump(_ms * 200);
      await _pump(tester, button(false));
      await tester.pump(_ms * 600);
      expect(find.byType(SunLoader), findsNothing);

      await _pump(tester, button(true));
      await tester.pump(_ms * 300);
      await tester.pump(_ms * 250);
      expect(find.byType(SunLoader), findsOneWidget);
      await _pump(tester, button(false));
      await tester.pumpAndSettle();
      expect(find.byType(SunLoader), findsNothing);
    });
  });

  testWidgets('a button says what it does, and nothing in it jumps',
      (tester) async {
    Widget button(bool busy) => Center(
          child: ShinePrimaryButton(
            label: 'Sign in',
            busyLabel: 'Signing in…',
            isLoading: busy,
            onPressed: () {},
          ),
        );
    await _pump(tester, button(false));
    final place = tester.getRect(find.byType(ShinePrimaryButton));
    await _pump(tester, button(true));
    await tester.pump(_ms * 300);
    expect(find.text('Signing in…'), findsOneWidget);
    for (final busy in [true, false]) {
      await _pump(tester, button(busy));
      double? sun;
      for (var i = 0; i < 40; i++) {
        await tester.pump(_ms * 16);
        expect(tester.takeException(), isNull);
        expect(tester.getRect(find.byType(ShinePrimaryButton)), place);
        final at = find.byType(SunLoader);
        if (at.evaluate().isEmpty) continue;
        final x = tester.getCenter(at).dx;
        if (sun != null) expect((x - sun).abs(), lessThan(14));
        sun = x;
      }
    }
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.byType(SunLoader), findsNothing);
  });

  group('words that turn into others', () {
    bool turning(WidgetTester tester) =>
        tester
            .widget<Opacity>(
              find.descendant(
                of: find.byType(MorphText),
                matching: find.byType(Opacity),
              ),
            )
            .opacity ==
        0;

    testWidgets('do it in every language and end as plain text',
        (tester) async {
      for (final (from, to) in const [
        ('Sign in', 'Signing in…'),
        ('Signing in…', 'Sign in'),
        ('Mobile number or farmer ID', 'Employee ID'),
        ('Employee ID', 'ఉద్యోగి ID'),
        ('ಸೈನ್ ಇನ್', 'ಸೈನ್ ಇನ್ ಆಗುತ್ತಿದೆ…'),
        ('', 'Sign in'),
        ('Sign in', ''),
      ]) {
        await _pump(tester, Center(child: MorphText(from)));
        await tester.pumpAndSettle();
        await _pump(tester, Center(child: MorphText(to)));
        for (var i = 0; i < 12; i++) {
          await tester.pump(_ms * 16);
          // Always there for a screen reader and for the layout.
          expect(find.text(to), findsOneWidget);
        }
        expect(turning(tester), isTrue);
        await tester.pumpAndSettle();
        expect(turning(tester), isFalse);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('can change their mind half way, and hold still when asked',
        (tester) async {
      await _pump(tester, const MorphText('Sign in'));
      await _pump(tester, const MorphText('Signing in…'));
      await tester.pump(_ms * 120);
      await _pump(tester, const MorphText('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);

      await _pump(tester, const MorphText('Signing in…'), reduced: true);
      await tester.pump();
      expect(turning(tester), isFalse);
    });
  });

  group('cleared words', () {
    late TextEditingController words;
    setUp(() => words = TextEditingController(text: 'green valley'));
    tearDown(() => words.dispose());

    Widget bar() => ShineSearchBar(controller: words, hint: 'Search farms');

    /// The hint of the field itself holds back while the words dissolve.
    bool dissolving(WidgetTester tester) =>
        tester
            .widget<TextField>(find.byType(TextField))
            .decoration!
            .hintStyle
            ?.color ==
        Colors.transparent;

    testWidgets('dissolve, by the cross or from elsewhere', (tester) async {
      for (final clear in [
        () => tester.tap(find.byIcon(Icons.close_rounded)),
        () async => words.clear(),
      ]) {
        words.text = 'green valley';
        await _pump(tester, bar());
        await tester.pumpAndSettle();
        expect(dissolving(tester), isFalse);
        await clear();
        await tester.pump();
        expect(words.text, isEmpty);
        expect(dissolving(tester), isTrue);
        await tester.pumpAndSettle();
        expect(dissolving(tester), isFalse);
        expect(find.byIcon(Icons.close_rounded), findsNothing);
      }
    });

    testWidgets('make room at once for a new letter', (tester) async {
      await _pump(tester, bar());
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump(_ms * 60);
      await tester.enterText(find.byType(TextField), 'h');
      await tester.pump();
      expect(dissolving(tester), isFalse);
      expect(find.text('h'), findsOneWidget);
    });

    testWidgets('do nothing for the last letter or with reduced motion',
        (tester) async {
      words.text = 'g';
      await _pump(tester, bar());
      words.clear();
      await tester.pump();
      expect(dissolving(tester), isFalse);

      words.text = 'green';
      await _pump(tester, bar(), reduced: true);
      words.clear();
      await tester.pump();
      expect(dissolving(tester), isFalse);
      expect(find.byType(Dissolve), findsOneWidget);
    });
  });

  group('the shapes of a page', () {
    testWidgets('are as wide as their place', (tester) async {
      await _pump(
        tester,
        const ShineShimmer(
          child: Column(children: [SkeletonBone(height: 80)]),
        ),
      );
      final shape = find.descendant(
        of: find.byType(SkeletonBone),
        matching: find.byType(CustomPaint),
      );
      expect(tester.getSize(shape), const Size(800, 80));
    });

    var taps = 0;
    setUp(() => taps = 0);

    Widget page({required bool loading, bool also = false}) => SkeletonReveal(
          ground: AppColors.canvas,
          child: ListView(
            children: [
              if (loading)
                const ShineShimmer(child: RowsSkeleton(count: 2))
              else
                TextButton(onPressed: () => taps++, child: const Text('Farm')),
              if (also) const ShineShimmer(child: RowsSkeleton(count: 1)),
            ],
          ),
        );

    SkeletonRevealState state(WidgetTester tester) =>
        tester.state(find.byType(SkeletonReveal));

    testWidgets('melt into it, and it can be used at once', (tester) async {
      await _pump(tester, page(loading: true));
      await tester.pump(_ms * 100);
      await _pump(tester, page(loading: false));
      expect(state(tester).isMelting, isTrue);
      await tester.tap(find.text('Farm'));
      expect(taps, 1);
      await tester.pumpAndSettle();
      expect(state(tester).isMelting, isFalse);
    });

    testWidgets('stay as they are while others are still there',
        (tester) async {
      await _pump(tester, page(loading: true, also: true));
      await tester.pump(_ms * 100);
      await _pump(tester, page(loading: false, also: true));
      await tester.pump(_ms * 16);
      expect(state(tester).isMelting, isFalse);
    });

    testWidgets('go with the page, and do not move with reduced motion',
        (tester) async {
      await _pump(tester, page(loading: true));
      await tester.pump(_ms * 100);
      await _pump(tester, const SizedBox());
      expect(tester.takeException(), isNull);

      await _pump(tester, page(loading: true), reduced: true);
      await tester.pump(_ms * 100);
      await _pump(tester, page(loading: false), reduced: true);
      expect(state(tester).isMelting, isFalse);
    });
  });
}
