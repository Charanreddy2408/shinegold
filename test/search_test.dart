import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_seed_data.dart';
import 'package:shine_gold/data/models/executive.dart';
import 'package:shine_gold/features/search/search_match.dart';
import 'package:shine_gold/features/search/search_sheet.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/farm_data.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';
import 'package:shine_gold/shared/utils/drafts.dart';
import 'package:shine_gold/shared/widgets/app_background.dart';
import 'package:shine_gold/shared/widgets/shine_bottom_nav.dart';
import 'package:shine_gold/core/network/saved_replies.dart';

void main() {
  final farms = MockSeedData.farms;

  group('matching', () {
    test('finds a farm by part of its name, place or crop', () {
      final first = farms.first;
      expect(
        findFarms(farms, first.name.substring(0, 4).toUpperCase()).first.name,
        first.name,
      );
      expect(findFarms(farms, first.crop).map((f) => f.crop).toSet(), {
        first.crop,
      });
      expect(findFarms(farms, 'zzzz'), isEmpty);
    });

    test('a name that starts with the words comes first', () {
      expect(matchScore('hill', 'Hilltop Agro'), 3);
      expect(matchScore('agro', 'Hilltop Agro'), 2);
      expect(matchScore('top', 'Hilltop Agro'), 1);
      expect(matchScore('agro hill', 'Hilltop Agro'), 2);
      expect(matchScore('', 'Hilltop Agro'), 0);
    });

    test('finds a phone number however it is typed', () {
      const phone = '+91 99887 76655';
      for (final typed in ['99887', '9988776655', '+91 99887', '7766']) {
        expect(matchesPhone(typed, phone), isTrue, reason: typed);
      }
      expect(matchesPhone('99', phone), isFalse);
      expect(matchesPhone('hill', phone), isFalse);
    });

    test('finds somebody of the team by name, ID or part of the number', () {
      const team = [
        Executive(
          id: 'e1',
          employeeId: 'EXEC001',
          name: 'Ravi Kumar',
          mobile: '9876543210',
        ),
        Executive(
          id: 'e2',
          employeeId: 'EXEC014',
          name: 'Srinivas Rao',
          mobile: '9440012345',
        ),
      ];
      for (final typed in ['Srinivas', 'exec014', '014', '44001', 'rao']) {
        expect(findTeam(team, typed).map((e) => e.id), ['e2'], reason: typed);
      }
      expect(findTeam(team, 'turmeric'), isEmpty);
    });

    test('works in Telugu and Kannada', () {
      expect(matchScore('లక్ష్మి', 'శ్రీ లక్ష్మి తోట'), 2);
      expect(matchScore('ಮಧು', 'ಮಧು'), 3);
    });
  });

  test('a half-written note survives closing the sheet', () {
    final first = Drafts.controller('note')..text = 'Leaves turning yellow';
    first.dispose();
    expect(Drafts.controller('note').text, 'Leaves turning yellow');
    Drafts.discard('note');
    expect(Drafts.controller('note').text, isEmpty);
  });

  group('sheet', () {
    var opened = '';
    var ran = 0;

    Widget app({String locale = 'en'}) {
      opened = '';
      ran = 0;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Builder(
              builder: (context) => ShineShell(
                currentIndex: 0,
                onBackHome: () {},
                onTap: (_) {},
                onSearch: (words) => showSearchEverything(
                  context,
                  words: words,
                  withVisits: false,
                  actions: [
                    SearchAction(
                      icon: Icons.add,
                      label: 'Add a farm',
                      run: () => ran++,
                    ),
                  ],
                ),
                items: const [
                  ShineNavItem(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home,
                    label: 'Home',
                  ),
                ],
                tabs: const [
                  AppBackground(
                    header: PageHeader(title: 'Home'),
                    child: SizedBox(),
                  ),
                ],
              ),
            ),
          ),
          GoRoute(
            path: '/farm/:id',
            builder: (_, state) {
              opened = state.pathParameters['id']!;
              return const Scaffold(body: Text('farm page'));
            },
          ),
        ],
      );
      return ProviderScope(
        overrides: [
          farmsProvider.overrideWith(
            (_) => SavedNotifier(
              SavedReplies(folder: () async => null),
              () async => farms,
            ),
          ),
          farmProvider.overrideWith(
            (_, id) => SavedNotifier(
              SavedReplies(folder: () async => null),
              () async => farms.firstWhere((f) => f.id == id),
            ),
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.forLocale(Locale(locale)),
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    testWidgets('any farm opens in two taps from a tab', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final locale in ['en', 'te', 'kn']) {
        await tester.pumpWidget(app(locale: locale));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.search_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.text(farms.first.name));
        await tester.pumpAndSettle();
        expect(opened, farms.first.id);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('Ctrl+K, type, arrows and Enter', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      Future<void> ctrlK() async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
      }

      await ctrlK();
      expect(find.text('Universal search'), findsOneWidget);
      // Pressing it again must not stack a second sheet.
      await ctrlK();
      expect(find.text('Universal search'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'add');
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(ran, 1);
      expect(find.text('Universal search'), findsNothing);

      await ctrlK();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(opened, farms[1].id);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('no match says what to do', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.search_rounded));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'qqqq');
      await tester.pump();
      expect(find.textContaining('qqqq'), findsWidgets);
      expect(find.textContaining('phone number'), findsWidgets);
    });

    testWidgets('no key hints on a phone', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.search_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Esc'), findsNothing);
      expect(find.text('Enter'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
