import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_auth_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/password_reset_request.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/repositories/auth_repository.dart';
import 'package:shine_gold/features/account/password_reset_steps.dart';
import 'package:shine_gold/features/auth/login_screen.dart';
import 'package:shine_gold/features/executive/profile/executive_profile_screen.dart';
import 'package:shine_gold/features/super_admin/profile/admin_profile_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/locale_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/widgets/shine_buttons.dart';

User _user(UserRole role) => User(
      id: 'u1',
      employeeId: 'EXEC001',
      name: 'Venkata Narasimhamurthy Charan Reddy',
      mobile: '+91 98765 43210',
      address: 'Balaji Hills Colony, Boduppal, Medchal-Malkajgiri, Telangana',
      role: role,
    );

class _Auth extends AuthRepository {
  _Auth() : super(MockAuthDataSource());

  String? status;
  bool requestFails = false;
  int logins = 0;
  String? saved;

  @override
  Future<AuthSession> login(String employeeId, String password) async {
    logins++;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    throw Exception('Invalid employee ID or password');
  }

  @override
  Future<PasswordResetStatusInfo> checkPasswordResetStatus(String id) async =>
      PasswordResetStatusInfo(
        employeeId: id,
        status: status,
        approved: status == 'approved',
        message: '',
      );

  @override
  Future<void> requestPasswordReset(String employeeId) async {
    if (requestFails) {
      status = 'pending';
      throw Exception('A request is already pending');
    }
    status = 'pending';
  }

  @override
  Future<void> setNewPassword({
    required String employeeId,
    required String newPassword,
    required String confirmPassword,
  }) async =>
      saved = newPassword;
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  _Auth? auth,
  UserRole? role,
  Size size = const Size(360, 740),
  double scale = 1,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (auth != null) authRepositoryProvider.overrideWithValue(auth),
        if (role != null) currentUserProvider.overrideWithValue(_user(role)),
      ],
      child: MaterialApp(
        theme: AppTheme.forLocale(locale),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('sign in can be filled by the phone and explains mistakes',
      (tester) async {
    final auth = _Auth();
    await _pump(tester, const LoginScreen(), auth: auth);
    await tester.tap(find.text('Shine Gold staff'));
    await tester.pump();

    final fields = tester.widgetList<EditableText>(find.byType(EditableText));
    expect(fields.first.autofillHints, [AutofillHints.username]);
    expect(fields.last.autofillHints, [AutofillHints.password]);

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(find.text('Enter your employee ID'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);
    expect(auth.logins, 0);

    await tester.enterText(find.byType(TextFormField).first, 'EXEC001');
    await tester.enterText(find.byType(TextFormField).last, 'wrong');
    await tester.tap(find.text('Sign in'));
    // A second tap while the first is on its way must do nothing.
    await tester.tap(find.text('Sign in'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(auth.logins, 1);
    expect(find.textContaining('do not match'), findsOneWidget);
  });

  testWidgets('a wrong password shakes the card and leaves the button alone',
      (tester) async {
    await _pump(tester, const LoginScreen(), auth: _Auth());
    // The sheet has risen into its place.
    await tester.pump(const Duration(seconds: 1));
    final lock = find.byIcon(Icons.lock_rounded);
    final asFarmer = tester.getRect(lock);
    await tester.tap(find.text('Shine Gold staff'));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getRect(lock), asFarmer);
    await tester.enterText(find.byType(TextFormField).first, 'EXEC001');
    await tester.enterText(find.byType(TextFormField).last, 'wrong');
    await tester.pump(const Duration(seconds: 1));

    final button = find.byType(ShinePrimaryButton);
    final field = find.byType(TextFormField).first;
    final place = tester.getRect(button), rest = tester.getRect(field);
    await tester.tap(find.text('Sign in'));
    var far = 0.0;
    for (var ms = 0; ms < 1000; ms += 16) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getRect(button).center, place.center);
      expect(tester.getSize(button), place.size);
      far = math.max(far, (tester.getRect(field).left - rest.left).abs());
    }
    expect(find.textContaining('do not match'), findsOneWidget);
    expect(far, greaterThan(4));
    expect(tester.getRect(field), rest);
  });

  testWidgets('the language can be changed before signing in', (tester) async {
    await _pump(tester, const LoginScreen(), auth: _Auth());
    await tester.tap(find.text('తెలుగు'));
    await tester.pump(const Duration(milliseconds: 300));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'te');
    expect(await LocaleNotifier.isLanguagePromptDone(), isTrue);
  });

  testWidgets('a new password goes from asking to approved to saved',
      (tester) async {
    final auth = _Auth();
    var done = false;
    await _pump(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: PasswordResetSteps(
            employeeId: 'EXEC001',
            onDone: () => done = true,
          ),
        ),
      ),
      auth: auth,
    );
    await tester.tap(find.text('Ask the admin'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Your request is sent'), findsOneWidget);

    await tester.tap(find.text('Check again'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Not approved yet'), findsOneWidget);

    // Approved while the app was in the background: it notices by itself.
    auth.status = 'approved';
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextFormField).first, 'secret1');
    await tester.enterText(find.byType(TextFormField).last, 'secret2');
    await tester.tap(find.text('Save password'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('The two passwords are not the same'), findsOneWidget);
    expect(auth.saved, isNull);

    await tester.enterText(find.byType(TextFormField).last, 'secret1');
    await tester.tap(find.text('Save password'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(auth.saved, 'secret1');
    expect(done, isTrue);
  });

  testWidgets('a request that was already made moves on instead of failing',
      (tester) async {
    await _pump(
      tester,
      Scaffold(body: PasswordResetSteps(employeeId: 'E', onDone: () {})),
      auth: _Auth()..requestFails = true,
    );
    await tester.tap(find.text('Ask the admin'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Check again'), findsOneWidget);
  });

  for (final locale in supportedAppLocales) {
    testWidgets('profiles fit a small phone with large text ($locale)',
        (tester) async {
      for (final (role, page) in [
        (UserRole.executive, const Scaffold(body: ExecutiveProfileScreen())),
        (UserRole.superAdmin, const AdminProfileScreen()),
      ]) {
        await _pump(
          tester,
          page,
          role: role,
          size: const Size(320, 640),
          scale: 1.3,
          locale: locale,
        );
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -900),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('logging out says what it costs first', (tester) async {
    await _pump(
      tester,
      const Scaffold(body: ExecutiveProfileScreen()),
      role: UserRole.executive,
      size: const Size(360, 1240),
    );
    await tester.tap(find.text('Log out'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Log out of this phone?'), findsOneWidget);
    expect(find.textContaining('you need signal'), findsOneWidget);
  });
}
