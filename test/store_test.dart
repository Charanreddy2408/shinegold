import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/network/api_exception.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/core/router/app_router.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_farm_datasource.dart';
import 'package:shine_gold/data/datasources/mock/mock_store_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/farm.dart';
import 'package:shine_gold/data/models/farmer_app.dart';
import 'package:shine_gold/data/models/store.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/features/store/buyback/farm_buyback_screen.dart';
import 'package:shine_gold/features/store/new_order/new_order_screen.dart';
import 'package:shine_gold/features/store/payment_check_screen.dart';
import 'package:shine_gold/features/store/payments_screen.dart';
import 'package:shine_gold/features/store/product_form_screen.dart';
import 'package:shine_gold/features/store/products_screen.dart';
import 'package:shine_gold/features/store/record_payment_screen.dart';
import 'package:shine_gold/features/store/staff_order_screen.dart';
import 'package:shine_gold/features/store/store_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/motion/slide_to_confirm.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';
import 'package:shine_gold/shared/providers/store_data.dart';

/// The shop on a server that can say no.
class _Shop extends MockStoreDataSource {
  Object? fails;
  Object? listFails;
  final keys = <String>[];
  final sent = <String>[];

  void _try(String what) {
    sent.add(what);
    if (fails != null) throw fails!;
  }

  @override
  Future<List<StaffOrder>> orders() async {
    if (listFails != null) throw listFails!;
    return super.orders();
  }

  @override
  Future<StaffOrder> placeOrder({
    required String farmId,
    required OrderDraft draft,
    required String actionKey,
  }) {
    keys.add(actionKey);
    _try('order');
    return super.placeOrder(farmId: farmId, draft: draft, actionKey: actionKey);
  }

  @override
  Future<void> setOrderStatus(String id, OrderStatus status) {
    _try(status.name);
    return super.setOrderStatus(id, status);
  }

  @override
  Future<void> approve(String paymentId) {
    _try('approve');
    return super.approve(paymentId);
  }

  @override
  Future<void> reject(String paymentId, String reason) {
    _try('reject: $reason');
    return super.reject(paymentId, reason);
  }
}

class _NoSignalFarms extends MockFarmDataSource {
  @override
  Future<List<Farm>> getFarms(
    FarmFilter filter, {
    double? userLat,
    double? userLng,
  }) async =>
      throw ApiException('No internet connection');
}

final _refused = ApiException(
  'Only an admin can give a discount over ₹500',
  statusCode: 400,
);

Future<GoRouter> _pump(
  WidgetTester tester,
  _Shop shop,
  String at, {
  UserRole role = UserRole.superAdmin,
  Size size = const Size(400, 1800),
  double scale = 1,
  String language = 'en',
  bool noFarms = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  Widget page(String path) => Scaffold(body: Text('page $path'));
  final router = GoRouter(
    initialLocation: at,
    routes: [
      GoRoute(
        path: AppRoutes.store,
        builder: (_, __) => const StoreScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, s) =>
                NewOrderScreen(farmId: s.uri.queryParameters['farm']),
          ),
          GoRoute(
            path: 'pay',
            builder: (_, s) =>
                RecordPaymentScreen(farmId: s.uri.queryParameters['farm']),
          ),
          GoRoute(
            path: 'orders/:id',
            builder: (_, s) => StaffOrderScreen(
              id: s.pathParameters['id']!,
              isNew: s.uri.queryParameters.containsKey('new'),
            ),
          ),
          GoRoute(
            path: 'payments',
            builder: (_, __) => const PaymentsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, s) =>
                    PaymentCheckScreen(id: s.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: 'buyback/:farm',
            builder: (_, s) =>
                FarmBuybackScreen(farmId: s.pathParameters['farm']!),
          ),
          GoRoute(
            path: 'products',
            builder: (_, __) => const ProductsScreen(),
            routes: [
              GoRoute(
                path: 'form',
                builder: (_, s) =>
                    ProductFormScreen(id: s.uri.queryParameters['id']),
              ),
            ],
          ),
          GoRoute(path: 'media', builder: (_, s) => page('media')),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  final locale = Locale(language);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (noFarms) farmDataSourceProvider.overrideWithValue(_NoSignalFarms()),
        storeSourceProvider.overrideWithValue(shop),
        moneySourceProvider.overrideWithValue(shop),
        postSourceProvider.overrideWithValue(shop),
        currentUserProvider.overrideWithValue(
          User(id: 'u1', employeeId: 'E1', name: 'Asha', role: role),
        ),
        savedRepliesProvider
            .overrideWithValue(SavedReplies(folder: () async => null)),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.forLocale(locale),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _slide(WidgetTester tester) async {
  final slide = find.byType(SlideToConfirm);
  await tester.timedDragFrom(
    tester.getTopLeft(slide) + const Offset(30, 30),
    Offset(tester.getSize(slide).width, 0),
    const Duration(milliseconds: 500),
  );
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a discount over the price is not sent', (tester) async {
    final shop = _Shop();
    await _pump(tester, shop, AppRoutes.storeNewOrder(farmId: 'farm-1'));
    await tester.tap(find.byTooltip('One more').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '999999');
    await tester.pump();
    await tester.tap(find.text('Place the order'));
    await tester.pumpAndSettle();
    expect(shop.sent, isEmpty);
  });

  testWidgets('an order is placed once and its bill opens', (tester) async {
    final shop = _Shop()..fails = _refused;
    await _pump(tester, shop, AppRoutes.storeNewOrder(farmId: 'farm-1'));
    await tester.tap(find.byTooltip('One more').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Place the order'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Only an admin can give'), findsOneWidget);

    shop.fails = null;
    await tester.tap(find.text('Place the order'));
    await tester.pumpAndSettle();
    expect(find.textContaining('is placed'), findsOneWidget);
    // Sent twice with one key, so the server cannot make two orders of it.
    expect(shop.keys, hasLength(2));
    expect(shop.keys.toSet(), hasLength(1));
  });

  testWidgets('an empty order is not sent', (tester) async {
    final shop = _Shop();
    await _pump(tester, shop, AppRoutes.storeNewOrder(farmId: 'farm-1'));
    await tester.tap(find.text('Place the order'));
    await tester.pumpAndSettle();
    expect(shop.sent, isEmpty);
  });

  testWidgets('a delivery needs a slide, and a refusal is said',
      (tester) async {
    final shop = _Shop()..fails = _refused;
    await _pump(tester, shop, AppRoutes.storeOrder('order-1049'));
    await tester.tap(find.byType(SlideToConfirm));
    await tester.pumpAndSettle();
    expect(shop.sent, isEmpty);

    await _slide(tester);
    expect(shop.sent, ['delivered']);
    expect(find.text('Ordered'), findsOneWidget);
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();

    shop.fails = null;
    await _slide(tester);
    expect(find.text('Ordered'), findsNothing);
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.byType(SlideToConfirm), findsNothing);
  });

  testWidgets('a payment is accepted with a slide', (tester) async {
    final shop = _Shop();
    await _pump(tester, shop, AppRoutes.storePayment('payment-6'));
    await _slide(tester);
    expect(shop.sent, ['approve']);
    expect(find.byType(SlideToConfirm), findsNothing);
    expect(find.text('To check'), findsNothing);
  });

  testWidgets('an executive has no slide on a payment', (tester) async {
    await _pump(
      tester,
      _Shop(),
      AppRoutes.store,
      role: UserRole.executive,
    );
    expect(find.text('Payments'), findsNothing);
    expect(find.textContaining('to check'), findsNothing);
  });

  testWidgets('bank money needs its number', (tester) async {
    await _pump(tester, _Shop(), AppRoutes.storePay(farmId: 'farm-1'));
    final save = find.text('Write down a payment').last;
    await tester.tap(find.text('UPI'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Amount in rupees'),
      '500',
    );
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    final number = find.widgetWithText(TextField, 'Bank or UPI number');
    expect(number, findsOneWidget);
    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
    expect(number, findsNothing);
  });

  testWidgets('an executive reads the prices but cannot change them',
      (tester) async {
    await _pump(
      tester,
      _Shop(),
      AppRoutes.storeProducts,
      role: UserRole.executive,
    );
    expect(find.text('Neem cake'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Add a product'), findsNothing);
  });

  testWidgets('a product that is not loaded is never added again',
      (tester) async {
    await _pump(tester, _Shop(), AppRoutes.storeProduct(id: 'p1'));
    expect(find.byType(ProductFormScreen), findsNothing);
    expect(find.byType(ProductsScreen), findsOneWidget);
  });

  testWidgets('no signal is not shown as no farms', (tester) async {
    await _pump(tester, _Shop(), AppRoutes.storeNewOrder(), noFarms: true);
    expect(find.text('No internet connection'), findsOneWidget);
    expect(find.text('Nothing here right now'), findsNothing);
  });

  testWidgets('a server without the shop says so', (tester) async {
    final shop = _Shop()
      ..listFails = DioException(
        requestOptions: RequestOptions(),
        response: Response(requestOptions: RequestOptions(), statusCode: 404),
      );
    await _pump(tester, shop, AppRoutes.store);
    expect(tester.takeException(), isNull);
    expect(find.text('Farmers still owe'), findsNothing);
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(find.textContaining(l10n.storeNotOn), findsOneWidget);
  });

  for (final language in ['en', 'te', 'kn']) {
    testWidgets('every page fits a small phone with large text, $language',
        (tester) async {
      for (final at in [
        AppRoutes.store,
        AppRoutes.storePayments,
        AppRoutes.storePayment('payment-6'),
        AppRoutes.storeOrder('order-1049'),
        AppRoutes.storeNewOrder(farmId: 'farm-1'),
        AppRoutes.storePay(farmId: 'farm-1'),
        AppRoutes.storeProducts,
        AppRoutes.storeProduct(),
        AppRoutes.storeBuyback('farm-1'),
      ]) {
        await _pump(
          tester,
          _Shop(),
          at,
          size: const Size(320, 640),
          scale: 1.3,
          language: language,
        );
        for (var i = 0; i < 6; i++) {
          expect(tester.takeException(), isNull, reason: at);
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -450),
            warnIfMissed: false,
          );
          await tester.pump(const Duration(milliseconds: 400));
        }
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
