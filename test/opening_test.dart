import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/core/router/app_router.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_auth_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/executive.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/repositories/auth_repository.dart';
import 'package:shine_gold/features/account/log_out.dart';
import 'package:shine_gold/features/auth/login_screen.dart';
import 'package:shine_gold/features/welcome/welcome_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/admin_data.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/farm_data.dart';
import 'package:shine_gold/shared/providers/locale_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';

const _session = AuthSession(
  token: 'a-real-token',
  user: User(
    id: 'a',
    employeeId: 'ADMIN001',
    name: 'Prasad',
    role: UserRole.superAdmin,
  ),
);

class _Auth extends AuthRepository {
  _Auth() : super(MockAuthDataSource());

  @override
  Future<User> getMe() async => _session.user;

  @override
  Future<void> logout({String? refreshToken}) async {}
}

SavedNotifier<T> _saved<T>(T data) => SavedNotifier<T>(
      SavedReplies(folder: () async => null),
      () async => data,
    );

class _Changes extends ChangeNotifier {
  void tell() => notifyListeners();
}

void main() {
  /// The real way in and out, with a bare page in place of the dashboard.
  Future<void> open(WidgetTester tester, {required bool signedIn}) async {
    SharedPreferences.setMockInitialValues({
      if (signedIn) 'auth_session': jsonEncode(_session.toJson()),
    });
    await LocaleNotifier.markLanguagePromptDone();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_Auth()),
        farmsProvider.overrideWith((_) => _saved(const [])),
        teamProvider.overrideWith((_) => _saved(const [])),
        adminStatsProvider.overrideWith(
          (_) => _saved(
            const DashboardStats(
              totalFarms: 0,
              farmersOnboarded: 0,
              totalExecutives: 0,
              totalVisits: 0,
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    final changes = _Changes();
    container.listen(authProvider, (_, __) => changes.tell());
    final router = GoRouter(
      refreshListenable: changes,
      redirect: (_, state) =>
          redirectFor(state.matchedLocation, container.read(authProvider)),
      routes: [
        GoRoute(
          path: AppRoutes.welcome,
          builder: (_, __) => const WelcomeScreen(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: AppRoutes.admin,
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => unawaited(logOut(context)),
              child: const Text('leave'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.forLocale(const Locale('en')),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> wait(WidgetTester tester, int milliseconds) async {
    for (var t = 0; t < milliseconds; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('takes its time for somebody who is signed in too',
      (tester) async {
    await open(tester, signedIn: true);
    await wait(tester, 2200);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    // The dashboard's farms are fetched in the meantime.
    final page = tester.element(find.byType(WelcomeScreen));
    expect(
      ProviderScope.containerOf(page).read(farmsProvider).data,
      isNotNull,
    );
    expect(find.text('leave'), findsNothing);
    await wait(tester, 800);
    expect(find.text('leave'), findsOneWidget);
  });

  testWidgets('comes again after logging out, and then the sign-in page',
      (tester) async {
    await open(tester, signedIn: true);
    await wait(tester, 3000);
    await tester.tap(find.text('leave'));
    await wait(tester, 500);
    await tester.tap(find.text('Log out'));
    // The saved pages are cleared from the phone, which takes real time.
    for (var i = 0; i < 20; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    await wait(tester, 800);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text('Log out'), findsNothing);
    await wait(tester, 2600);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await wait(tester, 1000);
  });
}
