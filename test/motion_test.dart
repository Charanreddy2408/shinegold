import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/motion/card_deck.dart';
import 'package:shine_gold/shared/motion/rolling_number.dart';
import 'package:shine_gold/shared/motion/slide_to_confirm.dart';
import 'package:shine_gold/shared/motion/springy.dart';
import 'package:shine_gold/shared/motion/steady_frames.dart';

Future<void> _pump(WidgetTester tester, Widget child, {bool reduced = false}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.forLocale(const Locale('en')),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(
            body: Center(child: SizedBox(width: 320, child: child)),
          ),
        ),
      ),
    );

void main() {
  group('a slide', () {
    var done = 0;
    var works = true;
    Widget slide() => SlideToConfirm(
          label: 'It arrived',
          onConfirmed: () async {
            done++;
            return works;
          },
        );
    setUp(() {
      done = 0;
      works = true;
    });

    Offset knob(WidgetTester tester) =>
        tester.getTopLeft(find.byType(SlideToConfirm)) + const Offset(30, 30);

    testWidgets('does nothing for a tap or a short pull', (tester) async {
      await _pump(tester, slide());
      await tester.tap(find.byType(SlideToConfirm));
      await tester.pumpAndSettle();
      await tester.timedDragFrom(
        knob(tester),
        const Offset(90, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(done, 0);
    });

    testWidgets('does it once when pulled across', (tester) async {
      await _pump(tester, slide());
      for (var i = 0; i < 2; i++) {
        await tester.timedDragFrom(
          knob(tester),
          const Offset(300, 0),
          const Duration(milliseconds: 600),
        );
        await tester.pumpAndSettle();
      }
      expect(done, 1);
    });

    testWidgets('can be tried again after it failed', (tester) async {
      works = false;
      await _pump(tester, slide());
      for (var i = 0; i < 2; i++) {
        await tester.timedDragFrom(
          knob(tester),
          const Offset(300, 0),
          const Duration(milliseconds: 600),
        );
        await tester.pumpAndSettle();
      }
      expect(done, 2);
    });

    testWidgets('is a button for a screen reader', (tester) async {
      final reader = tester.ensureSemantics();
      await _pump(tester, slide());
      final node = tester.getSemantics(find.bySemanticsLabel('It arrived'));
      expect(node, isSemantics(isButton: true, hasTapAction: true));
      reader.dispose();
    });
  });

  group('the deck', () {
    Widget deck(List<String> names) => CardDeck<String>(
          items: names,
          idOf: (name) => name,
          builder: (_, name) => Card(
            child: SizedBox(
              width: double.infinity,
              height: 120,
              child: Text(name),
            ),
          ),
        );
    String top(WidgetTester tester) =>
        tester.widget<Text>(find.byType(Text).hitTestable()).data!;

    testWidgets('goes round, and a small push comes back', (tester) async {
      await _pump(tester, deck(['a', 'b', 'c']));
      await tester.pumpAndSettle();
      expect(top(tester), 'a');
      Future<void> push(double far) async {
        await tester.timedDrag(
          find.byType(CardDeck<String>),
          Offset(far, 0),
          const Duration(seconds: 1),
        );
        await tester.pumpAndSettle();
      }

      await push(-50);
      expect(top(tester), 'a');
      for (final next in ['b', 'c', 'a']) {
        await push(-180);
        expect(top(tester), next);
      }
    });

    testWidgets('says who is on top, also to a screen reader', (tester) async {
      final reader = tester.ensureSemantics();
      final tops = <String>[];
      Widget told(List<String> names) => CardDeck<String>(
            items: names,
            idOf: (name) => name,
            onTop: tops.add,
            builder: (_, name) =>
                Card(child: SizedBox(height: 120, child: Text(name))),
          );
      await _pump(tester, told(['a', 'b', 'c']));
      await tester.pumpAndSettle();
      expect(tops, isEmpty);
      await tester.timedDrag(
        find.byType(CardDeck<String>),
        const Offset(-180, 0),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(tops, ['b']);

      tester.semantics.customAction(
        find.semantics.byAction(SemanticsAction.customAction),
        const CustomSemanticsAction(label: 'Next'),
      );
      await tester.pumpAndSettle();
      expect(tops, ['b', 'c']);

      // Dealt with elsewhere: the next one up is told too.
      await _pump(tester, told(['a', 'b']));
      await tester.pumpAndSettle();
      expect(tops, ['b', 'c', 'a']);
      reader.dispose();
    });

    testWidgets('shows the next one when the top one is dealt with',
        (tester) async {
      await _pump(tester, deck(['a', 'b']));
      await tester.pumpAndSettle();
      await _pump(tester, deck(['b']));
      await tester.pumpAndSettle();
      expect(top(tester), 'b');
    });
  });

  testWidgets('a rolling number is read as one number', (tester) async {
    final reader = tester.ensureSemantics();
    await _pump(tester, const RollingNumber('₹1,180'));
    await _pump(tester, const RollingNumber('₹12,360'));
    expect(find.bySemanticsLabel('₹12,360'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    reader.dispose();
  });

  testWidgets('a spring goes straight there with reduced motion',
      (tester) async {
    double? at;
    Widget spring(double to) => Springy(
          to: to,
          builder: (_, value, __) {
            at = value;
            return const SizedBox();
          },
        );
    await _pump(tester, spring(0), reduced: true);
    await _pump(tester, spring(1), reduced: true);
    await tester.pump();
    expect(at, 1);
  });

  test('a late frame holds a movement up and skips none of it', () {
    final clock = SteadyTime();
    List<int> shown(List<int> frames) => [
          for (final ms in frames)
            clock.at(Duration(milliseconds: ms)).inMilliseconds,
        ];
    // The frame after 33 took 400 ms. What is left of the movement goes on from
    // there, at the same pace as before.
    expect(shown([0, 16, 33, 433, 450, 466]), [0, 16, 33, 83, 100, 116]);
    // A phone that is only slow keeps the time of the clock on the wall.
    expect(shown([516, 566, 616]), [166, 216, 266]);
  });
}
