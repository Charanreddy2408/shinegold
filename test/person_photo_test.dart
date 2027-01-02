import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/widgets/person_photo.dart';
import 'package:shine_gold/shared/widgets/profile_photo_editor.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget photo, {
    String? own,
    bool still = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(
            User(
              id: 'a',
              employeeId: 'ADMIN001',
              name: 'Priya Mehta',
              role: UserRole.superAdmin,
              profilePhotoUrl: own,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.app,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: still),
            child: child!,
          ),
          home: Scaffold(
            body: Align(
              alignment: const Alignment(-0.5, -0.5),
              child: photo,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> wait(WidgetTester tester, int milliseconds) async {
    for (var t = 0; t < milliseconds; t += 20) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  const ravi = PersonPhoto(
    name: 'Ravi Kumar',
    photoUrl: 'https://example.com/ravi.jpg',
    radius: 48,
  );
  final large = find.byKey(const ValueKey('large photo'));
  final grown = find.descendant(of: large, matching: find.byType(ClipRRect));

  testWidgets('grows out of its place and goes back there', (tester) async {
    await pump(tester, ravi);
    final place = tester.getRect(find.byType(PersonPhoto));
    await tester.tap(find.byType(PersonPhoto));
    await tester.pump();
    expect(tester.getRect(grown), place);
    await wait(tester, 400);
    expect(tester.getSize(grown), const Size(600, 600));
    expect(find.text('Ravi Kumar'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await wait(tester, 180);
    expect(tester.getSize(grown).width, lessThan(300));
    await wait(tester, 200);
    expect(large, findsNothing);
    expect(
      tester
          .widget<Opacity>(
            find.descendant(
              of: find.byType(PersonPhoto),
              matching: find.byType(Opacity),
            ),
          )
          .opacity,
      1,
    );
  });

  testWidgets('a pull down closes it, a small one does not', (tester) async {
    await pump(tester, ravi);
    await tester.tap(find.byType(PersonPhoto));
    await wait(tester, 400);
    await tester.drag(large, const Offset(0, 60));
    await wait(tester, 400);
    expect(tester.getSize(grown), const Size(600, 600));
    await tester.drag(large, const Offset(0, 250));
    await wait(tester, 500);
    expect(large, findsNothing);
  });

  testWidgets('can be looked at closer with two fingers', (tester) async {
    await pump(tester, ravi);
    await tester.tap(find.byType(PersonPhoto));
    await wait(tester, 400);
    final one = await tester.startGesture(const Offset(380, 300));
    final two = await tester.startGesture(const Offset(420, 300));
    for (var i = 0; i < 10; i++) {
      await one.moveBy(const Offset(-15, 0));
      await two.moveBy(const Offset(15, 0));
      await tester.pump();
    }
    await one.up();
    await two.up();
    await wait(tester, 200);
    final view = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    expect(
      view.transformationController!.value.getMaxScaleOnAxis(),
      greaterThan(1.5),
    );
    // Then a pull moves the photo and does not close it.
    await tester.drag(large, const Offset(0, 250));
    await wait(tester, 500);
    expect(large, findsOneWidget);
  });

  testWidgets('initials do nothing', (tester) async {
    await pump(
      tester,
      const PersonPhoto(name: 'Ravi Kumar', photoUrl: '', radius: 48),
    );
    await tester.tap(find.text('RK'));
    await wait(tester, 400);
    expect(large, findsNothing);
  });

  testWidgets('only fades with reduced motion', (tester) async {
    await pump(tester, ravi, still: true);
    await tester.tap(find.byType(PersonPhoto));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    expect(tester.getSize(grown), const Size(600, 600));
  });

  testWidgets('your own opens large, and its camera still changes it',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(
      tester,
      const ProfilePhotoEditor(radius: 48),
      own: 'https://example.com/me.jpg',
    );
    expect(find.bySemanticsLabel('Change photo'), findsOneWidget);
    expect(
      tester.getSize(
        find.ancestor(
          of: find.byIcon(Icons.photo_camera_rounded),
          matching: find.byType(GestureDetector),
        ),
      ),
      const Size(48, 48),
    );
    await tester.tapAt(
      tester.getCenter(find.byType(PersonPhoto)) - const Offset(20, 20),
    );
    await wait(tester, 400);
    expect(large, findsOneWidget);
    expect(find.text('Change photo'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await pump(tester, const ProfilePhotoEditor(radius: 48));
    await tester.tapAt(
      tester.getCenter(find.byType(PersonPhoto)) - const Offset(20, 20),
    );
    await wait(tester, 400);
    expect(large, findsNothing);
    semantics.dispose();
  });
}
