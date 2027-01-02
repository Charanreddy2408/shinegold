import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/shared/widgets/quiet_refresh.dart';

void main() {
  late int asked;
  late DateTime now;
  setUp(() {
    asked = 0;
    now = DateTime(2027, 1, 2, 9);
    QuietRefresh.now = () => now;
  });
  tearDown(() => QuietRefresh.now = DateTime.now);

  Widget page({
    bool inFront = true,
    bool showsWork = false,
    TargetPlatform platform = TargetPlatform.android,
  }) =>
      MaterialApp(
        theme: AppTheme.app.copyWith(platform: platform),
        home: TickerMode(
          enabled: inFront,
          child: Scaffold(
            body: QuietRefresh(
              onRefresh: () async => asked++,
              showsWork: showsWork,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverList.builder(
                    itemCount: 30,
                    itemBuilder: (_, i) =>
                        SizedBox(height: 80, child: Text('row $i')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('a pull looks once and shows no circle, ${platform.name}',
        (tester) async {
      await tester.pumpWidget(page(platform: platform));
      final finger = await tester.startGesture(const Offset(300, 200));
      for (var i = 0; i < 20; i++) {
        await finger.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 16));
        expect(find.byType(RefreshProgressIndicator), findsNothing);
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(asked, 1);
      // The page is back where it was.
      expect(tester.getTopLeft(find.text('row 0')).dy, 0);

      // A second pull looks again. A small one and a scroll do not.
      await tester.drag(find.text('row 2'), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(asked, 2);
      await tester.drag(find.text('row 2'), const Offset(0, 50));
      await tester.pumpAndSettle();
      await tester.drag(find.text('row 2'), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.drag(find.text('row 5'), const Offset(0, 120));
      await tester.pumpAndSettle();
      expect(asked, 2);
    });
  }

  testWidgets('coming back to the app or the tab looks again, if it is a while',
      (tester) async {
    Future<void> leaveAndReturn() async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
    }

    await tester.pumpWidget(page());
    await leaveAndReturn();
    expect(asked, 0);
    now = now.add(const Duration(minutes: 5));
    await leaveAndReturn();
    expect(asked, 1);

    now = now.add(const Duration(minutes: 5));
    await tester.pumpWidget(page(inFront: false));
    // A tab nobody sees does nothing.
    await leaveAndReturn();
    expect(asked, 1);
    await tester.pumpWidget(page());
    await tester.pump();
    expect(asked, 2);
    await tester.pumpWidget(page(inFront: false));
    await tester.pumpWidget(page());
    await tester.pump();
    expect(asked, 2);
  });

  testWidgets('an answer somebody waits for still shows that it is asked',
      (tester) async {
    await tester.pumpWidget(page(showsWork: true));
    await tester.drag(find.text('row 2'), const Offset(0, 400));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
    expect(asked, 1);
  });
}
