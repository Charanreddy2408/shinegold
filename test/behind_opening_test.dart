import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/router/app_router.dart';
import 'package:shine_gold/data/datasources/mock/mock_auth_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/repositories/auth_repository.dart';
import 'package:shine_gold/shared/motion/behind_opening.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/services/app_start.dart';

class _Auth extends AuthRepository {
  _Auth(this.user) : super(MockAuthDataSource());

  final User user;

  @override
  Future<User> getMe() async => user;
}

const _frame = Duration(milliseconds: 16);

void main() {
  Widget page({required bool covered, VoidCallback? then}) => MaterialApp(
        home: BehindOpening(
          covered: covered,
          child: Builder(
            builder: (context) {
              if (then != null) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => BehindOpening.whenOpen(context, then),
                );
              }
              return InTurn(
                atOnce: 2,
                children: [for (var i = 0; i < 6; i++) Text('part $i')],
              );
            },
          ),
        ),
      );

  double seen(WidgetTester tester) =>
      tester.widget<Opacity>(find.byType(Opacity).first).opacity;

  testWidgets('the first parts are there at once, the others one a frame',
      (tester) async {
    await tester.pumpWidget(page(covered: false));
    expect(find.textContaining('part'), findsNWidgets(2));
    await tester.pump(_frame);
    expect(find.textContaining('part'), findsNWidgets(3));
    await tester.pumpAndSettle();
    expect(find.textContaining('part'), findsNWidgets(6));
  });

  testWidgets('behind the opening the page is made slowly and never seen',
      (tester) async {
    await tester.pumpWidget(page(covered: true));
    expect(BehindOpening.ready.value, isFalse);
    var most = 0;
    for (var i = 0, before = 0; i < 60; i++) {
      await tester.pump(_frame);
      final now = find.textContaining('part').evaluate().length;
      if (now - before > most) most = now - before;
      before = now;
    }
    expect(most, 1);
    expect(find.textContaining('part'), findsNWidgets(6));
    expect(BehindOpening.ready.value, isTrue);
    expect(seen(tester), 0);

    await tester.pumpWidget(page(covered: false));
    expect(seen(tester), 1);
    await tester.pumpAndSettle();
  });

  testWidgets('a page that is not finished when the opening goes is there',
      (tester) async {
    await tester.pumpWidget(page(covered: true));
    await tester.pump(_frame);
    await tester.pumpWidget(page(covered: false));
    expect(seen(tester), 1);
    await tester.pumpAndSettle();
    expect(find.textContaining('part'), findsNWidgets(6));
  });

  testWidgets('what may ask something waits until the opening has gone',
      (tester) async {
    var asked = 0;
    await tester.pumpWidget(page(covered: true, then: () => asked++));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(asked, 0);
    await tester.pumpWidget(page(covered: false));
    expect(asked, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(asked, greaterThan(0));
  });

  for (final (role, first) in const [
    (UserRole.superAdmin, '/admin/opening'),
    (UserRole.executive, '/executive/opening'),
    (UserRole.farmer, '/farmer/opening'),
    (null, '/'),
  ]) {
    test('the app starts at $first for ${role?.name ?? 'nobody'}', () async {
      final user = User(
          id: 'a',
          employeeId: 'A1',
          name: 'Prasad',
          role: role ?? UserRole.executive);
      SharedPreferences.setMockInitialValues({
        'language_prompt_done': true,
        if (role != null)
          'auth_session':
              jsonEncode(AuthSession(token: 'real', user: user).toJson()),
      });
      TestWidgetsFlutterBinding.ensureInitialized();
      await AppStart.load();
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(_Auth(user))],
      );
      addTearDown(container.dispose);
      final router = container.read(routerProvider);
      expect(router.routeInformationProvider.value.uri.path, first);
      // The rest of the sign-in is read before it is all put away.
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
  }
}
