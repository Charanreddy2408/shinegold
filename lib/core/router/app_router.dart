import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_motion.dart';
import '../../data/models/enums.dart';
import '../../data/models/user.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/executive/checkin/checkin_screen.dart';
import '../../features/executive/farm_detail/farm_detail_screen.dart';
import '../../features/executive/farms/farm_invitations_screen.dart';
import '../../features/leads/interaction_form_screen.dart';
import '../../features/leads/interactions_list_screen.dart';
import '../../features/executive/onboard_farm/farm_boundary_picker_screen.dart';
import '../../features/executive/onboard_farm/onboard_farm_screen.dart';
import '../../features/executive/shell/executive_shell.dart';
import '../../features/farmer/farm/report_screen.dart';
import '../../features/farmer/media/media_screen.dart';
import '../../features/farmer/money/buyback_screen.dart';
import '../../features/farmer/money/order_screen.dart';
import '../../features/farmer/money/orders_screen.dart';
import '../../features/farmer/money/pay_screen.dart';
import '../../features/farmer/money/payment_screen.dart';
import '../../features/farmer/money/points_screen.dart';
import '../../features/farmer/shell/farmer_shell.dart';
import '../../features/farmer/shop/product_screen.dart';
import '../../features/procurement/pickup_screen.dart';
import '../../features/procurement/plan_pickup_screen.dart';
import '../../features/procurement/procurement_screen.dart';
import '../../features/procurement/rates_screen.dart';
import '../../features/procurement/weigh/weigh_screen.dart';
import '../../features/store/add_report_screen.dart';
import '../../features/store/buyback/farm_buyback_screen.dart';
import '../../features/store/new_order/new_order_screen.dart';
import '../../features/store/payment_check_screen.dart';
import '../../features/store/payments_screen.dart';
import '../../features/store/product_form_screen.dart';
import '../../features/store/products_screen.dart';
import '../../features/store/record_payment_screen.dart';
import '../../features/store/staff_order_screen.dart';
import '../../features/store/store_screen.dart';
import '../../features/language/language_selection_screen.dart';
import '../../features/status/status_screen.dart';
import '../../features/super_admin/shell/admin_shell.dart';
import '../../features/visits/presentation/visit_report_screen.dart';
import '../../features/welcome/welcome_screen.dart';
import '../../data/models/interaction.dart';
import '../../shared/motion/behind_opening.dart';
import '../../shared/models/farm_boundary.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/weather_art.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

class AppRoutes {
  AppRoutes._();

  static const welcome = '/';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const languageSetup = '/language';
  static const executive = '/executive';
  static const onboardFarm = '/executive/onboard';
  static const boundaryPicker = '/executive/boundary-picker';
  static const admin = '/admin';
  static const farmDetail = '/farm/:id';
  static const checkin = '/checkin/:farmId';
  static const visitDetail = '/visit/:id';
  static const farmInvitations = '/executive/invitations';

  // Leads, for executives and admins
  static const interactions = '/leads';
  static const interactionNew = '/leads/new';
  static const interactionEdit = '/leads/:id';
  static String leadsOf(String personId) => '/leads?by=$personId';
  static const status = '/status';
  static const adminCreateFarm = '/admin/create-farm';
  static const procurement = '/procurement';
  static const procurementNew = '/procurement/new';
  static const procurementRates = '/procurement/rates';
  static String pickup(String id) => '/procurement/$id';
  static String weighPickup(String id) => '/procurement/$id/weigh';
  static const store = '/store';
  static const storePayments = '/store/payments';
  static const storeProducts = '/store/products';
  static const storeMedia = '/store/media';
  static String storeNewOrder({String? farmId}) => _forFarm('new', farmId);
  static String storePay({String? farmId}) => _forFarm('pay', farmId);
  static String storeReport({String? farmId}) => _forFarm('report', farmId);
  static String storeBuyback(String farmId) => '/store/buyback/$farmId';
  static String storeOrder(String id, {bool isNew = false}) =>
      '/store/orders/$id${isNew ? '?new=1' : ''}';
  static String storePayment(String id) => '/store/payments/$id';
  static String storeProduct({String? id}) =>
      '/store/products/form${id == null ? '' : '?id=$id'}';
  static String _forFarm(String page, String? farmId) =>
      '/store/$page${farmId == null ? '' : '?farm=$farmId'}';
  static const farmer = '/farmer';
  static const farmerOrders = '/farmer/orders';
  static const farmerPay = '/farmer/pay';
  static const farmerBuyback = '/farmer/buyback';
  static const farmerPoints = '/farmer/points';
  static const farmerMedia = '/farmer/media';
  static String farmerOrder(String id) => '/farmer/orders/$id';
  static String farmerPayment(String id) => '/farmer/pay/$id';
  static String farmerProduct(String id) => '/farmer/products/$id';
  static String farmerPickup(String id) => '/farmer/pickups/$id';
  static String farmerReport(String id) => '/farmer/reports/$id';

  /// Where each person starts.
  static String homeFor(UserRole? role) => switch (role) {
        UserRole.superAdmin => admin,
        UserRole.farmer => farmer,
        _ => executive,
      };

  /// The opening in front of that page, while the page is made behind it.
  static String openingOver(UserRole? role) => '${homeFor(role)}/$_opening';

  static const _opening = 'opening';
  static bool _isOpening(GoRouterState state) =>
      state.uri.path.endsWith('/$_opening');
}

/// Opens the status page once, however often it is asked for.
void openStatus(GoRouter router) {
  if (!isStatusOpen(router)) unawaited(router.push(AppRoutes.status));
}

bool isStatusOpen(GoRouter router) =>
    router.routerDelegate.currentConfiguration.matches.lastOrNull
        ?.matchedLocation ==
    AppRoutes.status;

/// Notifies [GoRouter] when auth state changes without recreating the router
/// instance.
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AsyncValue<AuthSession?>>(authProvider, (_, __) {
      notifyListeners();
    });
  }
}

/// Where somebody asking for [loc] goes instead, or null when it is theirs.
@visibleForTesting
String? redirectFor(String loc, AsyncValue<AuthSession?> authState) {
  // Whoever cannot get in needs it most.
  if (loc == AppRoutes.status) return null;
  if (authState.hasError) {
    if (loc == AppRoutes.welcome ||
        loc == AppRoutes.login ||
        loc == AppRoutes.forgotPassword) {
      return null;
    }
    return AppRoutes.login;
  }

  final session = authState.valueOrNull;
  final isAuthRoute = loc == AppRoutes.login || loc == AppRoutes.forgotPassword;
  final isWelcome = loc == AppRoutes.welcome;

  if (authState.isLoading && !isWelcome) return AppRoutes.welcome;

  if (session == null) {
    if (loc.startsWith('/executive') ||
        loc.startsWith('/admin') ||
        loc.startsWith('/farm') ||
        loc.startsWith('/checkin') ||
        loc.startsWith('/visit') ||
        loc.startsWith(AppRoutes.procurement) ||
        loc.startsWith(AppRoutes.store) ||
        loc.startsWith(AppRoutes.interactions) ||
        loc == AppRoutes.languageSetup) {
      return AppRoutes.login;
    }
    return null;
  }

  // Let welcome animation play on every cold start; it navigates itself.
  if (isWelcome) return null;

  // First sign-in (or the first after a deliberate logout): the language
  // screen comes before anything else. `null` means the flag hasn't been read
  // yet — the login flow re-checks it asynchronously, so don't guess here.
  final languagePromptDone = LocaleNotifier.languagePromptDoneCached;
  final homeForRole = AppRoutes.homeFor(session.user.role);

  if (loc == AppRoutes.languageSetup) {
    return languagePromptDone == true ? homeForRole : null;
  }

  if (languagePromptDone == false) return AppRoutes.languageSetup;

  if (isAuthRoute) return homeForRole;

  // Farmers see their own pages and nothing else, and nobody else sees those.
  final isFarmerPage =
      loc == AppRoutes.farmer || loc.startsWith('${AppRoutes.farmer}/');
  if (isFarmerPage != (session.user.role == UserRole.farmer)) {
    return homeForRole;
  }

  if (loc.startsWith('/executive') &&
      session.user.role == UserRole.superAdmin) {
    if (loc == AppRoutes.boundaryPicker) return null;
    return AppRoutes.admin;
  }

  if (loc.startsWith('/admin') && session.user.role == UserRole.executive) {
    return AppRoutes.executive;
  }

  if (loc == AppRoutes.adminCreateFarm &&
      session.user.role != UserRole.superAdmin) {
    return AppRoutes.executive;
  }

  return null;
}

/// Whoever is signed in gets their own page, with the opening in front of it.
String _firstPage(Ref ref) {
  final user = ref.read(authProvider).valueOrNull?.user;
  return user != null && LocaleNotifier.languagePromptDoneCached == true
      ? AppRoutes.openingOver(user.role)
      : AppRoutes.welcome;
}

/// The opening over the first page. It lifts off it: the field goes, and the
/// logo flies to its place in the corner.
GoRoute _openingRoute() => GoRoute(
      path: AppRoutes._opening,
      parentNavigatorKey: rootNavigatorKey,
      pageBuilder: (_, state) => CustomTransitionPage(
        key: state.pageKey,
        opaque: false,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: AppMotion.lift,
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation.drive(
            CurveTween(curve: const Interval(0.3, 1, curve: Curves.easeInOut)),
          ),
          child: child,
        ),
        child: const WelcomeScreen(overHome: true),
      ),
    );

/// [home], made behind the opening when that is in front.
Widget _home(GoRouterState state, Widget home) =>
    BehindOpening(covered: AppRoutes._isOpening(state), child: home);

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefreshNotifier(ref);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: _firstPage(ref),
    refreshListenable: refresh,
    redirect: (context, state) =>
        redirectFor(state.matchedLocation, ref.read(authProvider)),
    errorBuilder: (context, _) => Scaffold(
      body: ShineEmptyState(
        icon: Icons.link_off_rounded,
        weather: Weather.lost,
        title: context.l10n.pageNotFound,
        subtitle: context.l10n.pageNotFoundHelp,
        action: ShineSecondaryButton(
          label: context.l10n.goHome,
          onPressed: () => context.go(AppRoutes.welcome),
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        // Only seen on the way out of the app: the field comes up softly.
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          transitionDuration: AppMotion.sheet,
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
          child: const WelcomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        // The opening and this page are one shot of the same field. So only the
        // words change over, at the start, while the logo flies up and the
        // field glides into its place.
        pageBuilder: (_, state) => CustomTransitionPage(
          key: state.pageKey,
          transitionDuration: AppMotion.reveal,
          reverseTransitionDuration: AppMotion.exit,
          transitionsBuilder: (_, animation, __, child) => FadeTransition(
            opacity: animation.drive(
              CurveTween(
                curve: const Interval(0, 0.3, curve: AppMotion.easeOut),
              ),
            ),
            child: child,
          ),
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.status,
        builder: (_, __) => const StatusScreen(),
      ),
      GoRoute(
        path: AppRoutes.languageSetup,
        builder: (_, __) => const LanguageSelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.executive,
        builder: (_, state) => _home(state, const ExecutiveShell()),
        routes: [
          _openingRoute(),
          GoRoute(
            path: 'boundary-picker',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, state) {
              final args = state.extra;
              return args is BoundaryPickerArgs
                  ? FarmBoundaryPickerScreen(
                      corners: args.corners,
                      position: args.position,
                    )
                  : const FarmBoundaryPickerScreen();
            },
          ),
          GoRoute(
            path: 'onboard',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, __) => const OnboardFarmScreen(),
          ),
          GoRoute(
            path: 'invitations',
            parentNavigatorKey: rootNavigatorKey,
            builder: (_, __) => const FarmInvitationsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.interactions,
        builder: (_, state) =>
            InteractionsListScreen(by: state.uri.queryParameters['by']),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, __) => const InteractionFormScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (_, state) {
              final existing = state.extra;
              return EditLeadScreen(
                id: state.pathParameters['id']!,
                lead: existing is FarmerInteraction ? existing : null,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.adminCreateFarm,
        builder: (_, __) => const OnboardFarmScreen(isAdminCreate: true),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (_, state) => _home(state, const AdminShell()),
        routes: [_openingRoute()],
      ),
      GoRoute(
        path: AppRoutes.farmer,
        builder: (_, state) => _home(state, const FarmerShell()),
        routes: [
          _openingRoute(),
          GoRoute(
            path: 'orders',
            builder: (_, __) => const OrdersScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    OrderScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: 'pay',
            builder: (_, __) => const PayScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    PaymentScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: 'buyback',
            builder: (_, __) => const BuybackScreen(),
          ),
          GoRoute(
            path: 'points',
            builder: (_, __) => const PointsScreen(),
          ),
          GoRoute(
            path: 'media',
            builder: (_, __) => const MediaScreen(),
          ),
          GoRoute(
            path: 'products/:id',
            builder: (_, state) =>
                ProductScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'pickups/:id',
            builder: (_, state) =>
                PickupScreen(id: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'reports/:id',
            builder: (_, state) =>
                ReportScreen(id: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.procurement,
        builder: (_, __) => const ProcurementScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, state) =>
                PlanPickupScreen(farmId: state.uri.queryParameters['farm']),
          ),
          GoRoute(path: 'rates', builder: (_, __) => const RatesScreen()),
          GoRoute(
            path: ':id',
            builder: (_, state) =>
                PickupScreen(id: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'weigh',
                builder: (_, state) =>
                    WeighScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.store,
        builder: (_, __) => const StoreScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, state) =>
                NewOrderScreen(farmId: state.uri.queryParameters['farm']),
          ),
          GoRoute(
            path: 'pay',
            builder: (_, state) =>
                RecordPaymentScreen(farmId: state.uri.queryParameters['farm']),
          ),
          GoRoute(
            path: 'report',
            builder: (_, state) =>
                AddReportScreen(farmId: state.uri.queryParameters['farm']),
          ),
          GoRoute(
            path: 'buyback/:farmId',
            builder: (_, state) =>
                FarmBuybackScreen(farmId: state.pathParameters['farmId']!),
          ),
          GoRoute(
            path: 'orders/:id',
            builder: (_, state) => StaffOrderScreen(
              id: state.pathParameters['id']!,
              isNew: state.uri.queryParameters.containsKey('new'),
            ),
          ),
          GoRoute(
            path: 'payments',
            builder: (_, __) => const PaymentsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    PaymentCheckScreen(id: state.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: 'products',
            builder: (_, __) => const ProductsScreen(),
            routes: [
              GoRoute(
                path: 'form',
                builder: (_, state) =>
                    ProductFormScreen(id: state.uri.queryParameters['id']),
              ),
            ],
          ),
          GoRoute(
            path: 'media',
            builder: (_, __) => const MediaScreen(isStaff: true),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.farmDetail,
        builder: (_, state) => FarmDetailScreen(
          farmId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.checkin,
        builder: (_, state) => CheckinScreen(
          farmId: state.pathParameters['farmId']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.visitDetail,
        builder: (_, state) => VisitReportScreen(
          visitId: state.pathParameters['id']!,
        ),
      ),
    ],
  );

  ref.onDispose(() {
    refresh.dispose();
    router.dispose();
  });

  return router;
});
