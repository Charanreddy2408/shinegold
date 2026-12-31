import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/network/api_exception.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/core/router/app_router.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_auth_datasource.dart';
import 'package:shine_gold/data/datasources/mock/mock_farmer_app_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/farmer_app.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/repositories/auth_repository.dart';
import 'package:shine_gold/features/account/new_password_fields.dart';
import 'package:shine_gold/features/auth/login_screen.dart';
import 'package:shine_gold/features/farmer/farm/my_farm_screen.dart';
import 'package:shine_gold/features/farmer/farm/report_screen.dart';
import 'package:shine_gold/features/farmer/home/farmer_home_screen.dart';
import 'package:shine_gold/features/farmer/media/media_screen.dart';
import 'package:shine_gold/features/farmer/money/buyback_screen.dart';
import 'package:shine_gold/features/farmer/money/money_screen.dart';
import 'package:shine_gold/features/farmer/money/order_screen.dart';
import 'package:shine_gold/features/farmer/money/orders_screen.dart';
import 'package:shine_gold/features/farmer/money/pay_screen.dart';
import 'package:shine_gold/features/farmer/money/payment_screen.dart';
import 'package:shine_gold/features/farmer/money/points_screen.dart';
import 'package:shine_gold/features/farmer/profile/change_farmer_password.dart';
import 'package:shine_gold/features/farmer/profile/farmer_profile_screen.dart';
import 'package:shine_gold/features/farmer/shop/product_screen.dart';
import 'package:shine_gold/features/farmer/shop/shop_screen.dart';
import 'package:shine_gold/features/farmer/widgets/balance_card.dart';
import 'package:shine_gold/features/farmer/shop/product_art.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/farmer_data.dart';
import 'package:shine_gold/shared/providers/locale_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';
import 'package:shine_gold/shared/utils/farmer_login.dart';
import 'package:shine_gold/shared/utils/mobile_number.dart';
import 'package:shine_gold/shared/utils/money.dart';
import 'package:shine_gold/shared/widgets/shine_buttons.dart';

const _long = 'Venkata Satyanarayana Reddy Gopavarapu Chinnappagari';

User _user(UserRole role) => User(
      id: 'u',
      employeeId: role == UserRole.farmer ? '' : 'EXEC001',
      name: _long,
      mobile: '9848012345',
      address: '',
      role: role,
    );

class _Auth extends AuthRepository {
  _Auth({this.status}) : super(MockAuthDataSource());

  /// What signing in answers with.
  final int? status;
  final tries = <(String, String)>[];

  @override
  Future<void> changeFarmerPassword({
    required String current,
    required String next,
  }) async =>
      throw ApiException('In English', statusCode: status);

  @override
  Future<AuthSession> loginFarmer(String login, String password) async {
    tries.add((login, password));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    throw ApiException('Not found', statusCode: status);
  }
}

/// The mock farmer, with replies that can be emptied, failed or replaced.
class _App extends MockFarmerAppDataSource {
  bool empty = false;
  bool offline = false;
  PaymentStatus? answer;
  final keys = <String>[];
  int failures = 0;
  int? refusal;

  Future<T> _or<T>(Future<T> Function() full, T nothing) async {
    if (offline) throw ApiException('No internet connection');
    if (empty) return nothing;
    return full();
  }

  @override
  Future<FarmerAccount> getAccount() =>
      _or(super.getAccount, FarmerAccount.fromJson(const {}));
  @override
  Future<FarmerBalance> getBalance() =>
      _or(super.getBalance, FarmerBalance.fromJson(const {}));
  @override
  Future<List<Product>> listProducts() => _or(super.listProducts, []);
  @override
  Future<List<FarmerOrder>> listOrders() => _or(super.listOrders, []);
  @override
  Future<List<FarmerPayment>> listPayments() => _or(super.listPayments, []);
  @override
  Future<Buyback> getBuyback() =>
      _or(super.getBuyback, Buyback.fromJson(const {}));
  @override
  Future<PointsWallet> getPoints() =>
      _or(super.getPoints, PointsWallet.fromJson(const {}));
  @override
  Future<List<FarmReport>> listReports() => _or(super.listReports, []);
  @override
  Future<List<MediaItem>> listMedia() => _or(super.listMedia, []);

  @override
  Future<FarmerPayment> startPayment(
    int amount, {
    required String actionKey,
  }) async {
    keys.add(actionKey);
    if (failures-- > 0) throw ApiException('No internet connection');
    if (refusal != null) throw ApiException('In English', statusCode: refusal);
    return super.startPayment(amount, actionKey: actionKey);
  }

  @override
  Future<FarmerPayment> getPayment(String id) async => answer == null
      ? await super.getPayment(id)
      : FarmerPayment(
          id: id,
          amount: 390000,
          status: answer!,
          method: PaymentMethod.online,
          at: DateTime(2026, 12, 30),
          checkoutUrl: 'https://example.com/pay',
        );
}

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  _App? app,
  AuthRepository? auth,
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
      key: UniqueKey(),
      overrides: [
        savedRepliesProvider
            .overrideWithValue(SavedReplies(folder: () async => null)),
        farmerAppProvider.overrideWithValue(app ?? _App()),
        if (auth != null)
          authRepositoryProvider.overrideWithValue(auth)
        else
          currentUserProvider.overrideWithValue(_user(UserRole.farmer)),
      ],
      child: MaterialApp.router(
        theme: AppTheme.forLocale(locale),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, __) => home),
            GoRoute(
              path: '/farmer/pay/:id',
              builder: (_, s) => PaymentScreen(id: s.pathParameters['id']!),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 1500));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the sun is full only when every rupee is paid', () {
    int rays(int billed, int paid) => BalanceCard.raysFor(
          FarmerBalance(billed: billed, paid: paid, checking: 0),
        );
    expect(rays(0, 0), 0);
    expect(rays(100000, 0), 0);
    expect(rays(100000, 1), 1);
    expect(rays(100000, 99999), 11);
    expect(rays(100000, 100000), 12);
  });

  test('money sent and still being checked is not asked for again', () {
    const balance =
        FarmerBalance(billed: 690000, paid: 100000, checking: 200000);
    expect(balance.toPay, 390000);
    const over = FarmerBalance(billed: 100, paid: 100, checking: 500);
    expect(over.toPay, 0);
  });

  test('rupees are read and written exactly', () {
    expect(rupees(12345600), '₹1,23,456');
    expect(rupees(27550), '₹275.50');
    expect(paiseFrom('275.5'), 27550);
    expect(paiseFrom('1,180'), 118000);
    expect(paiseFrom(''), isNull);
  });

  test('a mobile number is understood however it is written', () {
    expect(tenDigitMobile('+91 98480 12345'), '9848012345');
    expect(tenDigitMobile('09848012345'), '9848012345');
    expect(tenDigitMobile('98480'), isNull);
  });

  test('a login is a mobile number or a farmer ID', () {
    expect(farmerLogin('+91 98480 12345'), '9848012345');
    expect(farmerLogin('104233'), 'SG104233');
    expect(farmerLogin('SG-104233'), 'SG104233');
    expect(farmerLogin('98480 1234'), isNull);
    expect(farmerLogin('12'), isNull);
    expect(showFarmerId('SG104233'), 'SG-104233');
  });

  test('the first passwords anybody would try are refused', () {
    for (final pin in ['111111', '123456', '654321', '000000']) {
      expect(isEasyPassword(pin), isTrue, reason: pin);
    }
    expect(isEasyPassword('246810'), isFalse);
    expect(isEasyPassword('482913'), isFalse);
  });

  testWidgets('a farmer signs in with a mobile number or a farmer ID',
      (tester) async {
    final auth = _Auth(status: 401);
    await _pump(tester, const LoginScreen(), auth: auth);
    final fields =
        tester.widgetList<EditableText>(find.byType(EditableText)).toList();
    expect(fields.map((f) => f.keyboardType),
        [TextInputType.phone, TextInputType.text]);
    expect(fields.last.autofillHints, [AutofillHints.password]);
    expect(fields.last.obscureText, isTrue);
    // The whole box can be tapped, not only its middle.
    expect(
      tester.getSize(find.byType(TextField).last).height,
      greaterThanOrEqualTo(56),
    );

    await tester.tap(find.text('Sign in'));
    await tester.pump();
    expect(auth.tries, isEmpty);
    expect(find.text('Enter your password'), findsOneWidget);

    await tester.enterText(find.byType(EditableText).first, '9848012345');
    await tester.enterText(find.byType(EditableText).last, '482913');
    await tester.tap(find.text('Sign in'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(auth.tries, [('9848012345', '482913')]);
    expect(find.textContaining('do not match'), findsOneWidget);

    // The same box takes the ID on the farmer's card, digits alone.
    await tester.enterText(find.byType(EditableText).first, '104233');
    await tester.tap(find.text('Sign in'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(auth.tries.last, ('SG104233', '482913'));
  });

  testWidgets('too many wrong passwords says how long to wait', (tester) async {
    await _pump(tester, const LoginScreen(), auth: _Auth(status: 429));
    await tester.enterText(find.byType(EditableText).first, '9848012345');
    await tester.enterText(find.byType(EditableText).last, '482913');
    await tester.tap(find.text('Sign in'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('15 minutes'), findsOneWidget);
  });

  testWidgets('a phone staff used last opens on the staff sign-in',
      (tester) async {
    SharedPreferences.setMockInitialValues({'last_employee_id': 'EXEC001'});
    await _pump(tester, const LoginScreen(), auth: _Auth());
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .controller
          .text,
      'EXEC001',
    );
    expect(find.text('Employee ID'), findsOneWidget);
  });

  for (final (role, asked, lands) in [
    (UserRole.farmer, '/executive', '/farmer'),
    (UserRole.farmer, '/admin', '/farmer'),
    (UserRole.farmer, '/farm/f1', '/farmer'),
    (UserRole.farmer, '/farmer/points', '/farmer/points'),
    (UserRole.executive, '/farmer', '/executive'),
    (UserRole.superAdmin, '/farmer/pay', '/admin'),
    (null, '/farmer/orders', '/login'),
    (UserRole.farmer, '/procurement/p1', '/farmer'),
    (UserRole.executive, '/farmer/pickups/p1', '/executive'),
    (null, '/procurement', '/login'),
  ]) {
    test('${role?.name ?? 'nobody'} asking for $asked gets $lands', () async {
      await LocaleNotifier.markLanguagePromptDone();
      final session = role == null
          ? null
          : AuthSession(user: _user(role), token: 'a', refreshToken: 'r');
      expect(redirectFor(asked, AsyncData(session)) ?? asked, lands);
    });
  }

  testWidgets('trying again after no signal does not pay twice',
      (tester) async {
    final app = _App()..failures = 1;
    await _pump(tester, const PayScreen(), app: app);
    await tester.tap(find.text('Pay ₹3,900'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(PayScreen), findsOneWidget);
    await tester.tap(find.text('Pay ₹3,900'));
    await tester.pump(const Duration(seconds: 1));
    expect(app.keys, hasLength(2));
    expect(app.keys.toSet(), hasLength(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a balance that changed meanwhile is explained', (tester) async {
    await _pump(tester, const PayScreen(), app: _App()..refusal = 400);
    await tester.tap(find.text('Pay ₹3,900'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('has changed'), findsOneWidget);
    expect(find.text('In English'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a wrong current password is explained in Telugu',
      (tester) async {
    await _pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showChangeFarmerPassword(context),
          child: const Text('open'),
        ),
      ),
      auth: _Auth(status: 400),
      locale: const Locale('te'),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, '246810');
    await tester.enterText(find.byType(EditableText).last, '482913');
    await tester.pump();
    await tester.tap(find.byType(ShinePrimaryButton));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('సరిగ్గా లేదు'), findsOneWidget);
  });

  test('the pack a product comes in is read from its size', () {
    for (final (pack, drawn) in [
      ('50 kg bag', ProductPack.sack),
      ('1 litre', ProductPack.bottle),
      ('500 ml', ProductPack.bottle),
      ('1 kg', ProductPack.pouch),
      ('250 g', ProductPack.pouch),
      ('', ProductPack.pouch),
    ]) {
      expect(ProductPack.of(pack), drawn, reason: pack);
    }
  });

  testWidgets('only an amount that is owed can be paid', (tester) async {
    final app = _App();
    await _pump(tester, const PayScreen(), app: app);
    await tester.tap(find.text('Another amount'));
    await tester.pump();
    for (final (typed, said) in [
      ('5000', 'You only need to pay ₹3,900'),
      ('0.5', 'Enter ₹1 or more'),
    ]) {
      await tester.enterText(find.byType(TextField), typed);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.textContaining(said), findsOneWidget);
    }
    expect(app.keys, isEmpty);
  });

  for (final (status, said) in [
    (PaymentStatus.created, 'Do not pay again'),
    (PaymentStatus.underReview, 'Do not pay again'),
    (PaymentStatus.paid, 'Payment received'),
    (PaymentStatus.failed, 'call Shine Gold before you pay again'),
  ]) {
    testWidgets('a ${status.name} payment is explained', (tester) async {
      await _pump(
        tester,
        const PaymentScreen(id: 'x'),
        app: _App()..answer = status,
      );
      expect(find.textContaining(said), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('a payment page keeps asking until the money is in',
      (tester) async {
    final app = _App()..answer = PaymentStatus.created;
    await _pump(tester, const PaymentScreen(id: 'x'), app: app);
    expect(find.text('Waiting for your payment'), findsOneWidget);
    app.answer = PaymentStatus.paid;
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(find.text('Payment received'), findsOneWidget);
  });

  testWidgets('the order message has everything the executive needs',
      (tester) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final opened = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        opened.add((call.arguments as Map)['url'] as String);
        return true;
      },
    );
    await _pump(tester, const ProductScreen(id: 'p4'));
    await tester.tap(find.byTooltip('One more'));
    await tester.pump();
    expect(find.text('₹2,360'), findsOneWidget);
    await tester.tap(find.text('Order on WhatsApp'));
    await tester.pump();
    final message = Uri.decodeComponent(opened.first);
    for (final part in [_long, '9848012345', 'Neem cake', '40 kg', '2']) {
      expect(message, contains(part));
    }
  });

  final screens = <String, Widget Function()>{
    'home': () => const FarmerHomeScreen(),
    'shop': () => const ShopScreen(),
    'money': () => const MoneyScreen(),
    'farm': () => const MyFarmScreen(),
    'orders': () => const OrdersScreen(),
    'order': () => const OrderScreen(id: 'o2'),
    'product': () => const ProductScreen(id: 'p1'),
    'buyback': () => const BuybackScreen(),
    'points': () => const PointsScreen(),
    'media': () => const MediaScreen(),
    'pay': () => const PayScreen(),
  };
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('$name fits a small phone in all languages and states',
        (tester) async {
      for (final language in ['en', 'te', 'kn']) {
        for (final app in [
          _App(),
          _App()..empty = true,
          _App()..offline = true,
        ]) {
          await _pump(
            tester,
            screen(),
            app: app,
            size: const Size(320, 640),
            scale: 1.3,
            locale: Locale(language),
          );
          expect(tester.takeException(), isNull);
        }
      }
    });
  }

  for (final MapEntry(key: name, value: screen) in {
    ...screens,
    'sign-in': () => const LoginScreen(),
    'payment': () => const PaymentScreen(id: 'pay2'),
    'profile': () => const FarmerProfileScreen(),
    'report': () => const ReportScreen(id: 'r2'),
  }.entries) {
    testWidgets('$name can be tapped, heard and read', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        screen(),
        auth: name == 'sign-in' ? _Auth() : null,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }

  testWidgets('a first look with no signal says so and tries again',
      (tester) async {
    final app = _App()..offline = true;
    await _pump(tester, const ShopScreen(), app: app);
    expect(find.text('Neem cake'), findsNothing);
    app.offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Neem cake'), findsOneWidget);
  });
}
