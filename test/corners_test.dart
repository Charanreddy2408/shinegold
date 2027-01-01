import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_spacing.dart';
import 'package:shine_gold/shared/widgets/corners.dart';
import 'package:shine_gold/shared/widgets/quick_action.dart';
import 'package:shine_gold/shared/widgets/shine_card.dart';

void main() {
  test('both corners turn round one point', () {
    expect(AppSpacing.inner(12, 4), 8);
    // A border that takes up room counts.
    expect(AppSpacing.inner(12, 1 + 4), 7);
  });

  test('never under half, and back to its own far away', () {
    expect(AppSpacing.inner(12, 11), 6);
    expect(AppSpacing.inner(12, 6, own: 12), 6);
    expect(AppSpacing.inner(12, 24, own: 12), 12);
    expect(AppSpacing.inner(12, 90, own: 10), 10);
    var last = 0.0;
    for (var gap = 6.0; gap <= 24; gap++) {
      final now = AppSpacing.inner(12, gap, own: 12);
      expect(now, greaterThanOrEqualTo(last));
      last = now;
    }
  });

  testWidgets('a button fits the card it is put in, and is itself outside',
      (tester) async {
    double radius() {
      final shape = tester
          .widget<Material>(
            find.descendant(
              of: find.byType(QuickAction),
              matching: find.byType(Material),
            ),
          )
          .shape! as RoundedSuperellipseBorder;
      return (shape.borderRadius as BorderRadius).topLeft.x;
    }

    final button = QuickAction(icon: Icons.call, label: 'Call', onTap: () {});
    Widget page(Widget child) => MaterialApp(home: Center(child: child));

    await tester.pumpWidget(page(button));
    expect(radius(), AppSpacing.radiusMd);
    await tester.pumpWidget(page(ShineCard(child: button)));
    expect(
      radius(),
      AppSpacing.inner(
        AppSpacing.radiusLg,
        AppSpacing.lg,
        own: AppSpacing.radiusMd,
      ),
    );
    await tester.pumpWidget(
      page(Corners(outer: 24, gap: 8, child: button)),
    );
    expect(radius(), 16);
  });
}
