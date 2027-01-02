import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/network/api_exception.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/core/router/app_router.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_interaction_datasource.dart';
import 'package:shine_gold/data/datasources/mock/mock_seed_data.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/interaction.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/repositories/interaction_repository.dart';
import 'package:shine_gold/features/leads/interaction_form_screen.dart';
import 'package:shine_gold/features/leads/interactions_list_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/admin_data.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';

class _Leads extends InteractionRepository {
  _Leads({String me = 'exec-1', this.refused})
      : super(MockInteractionDataSource(userId: () => me));

  /// What a server from before admins had leads answers.
  final Object? refused;

  @override
  Future<List<FarmerInteraction>> listAll() async {
    if (refused != null) throw refused!;
    return super.listAll();
  }

  int failures = 0;
  final keys = <String?>[];
  final created = <CreateInteractionRequest>[];

  @override
  Future<FarmerInteraction> create(
    CreateInteractionRequest request, {
    String? actionKey,
  }) {
    keys.add(actionKey);
    if (failures-- > 0) throw Exception('No signal');
    created.add(request);
    return super.create(request, actionKey: actionKey);
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Leads leads, {
  String at = AppRoutes.interactions,
  Size size = const Size(360, 1400),
  double scale = 1,
  Locale locale = const Locale('en'),
  bool admin = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final router = GoRouter(
    initialLocation: at,
    routes: [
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
            builder: (_, state) => EditLeadScreen(
              id: state.pathParameters['id']!,
              lead: state.extra as FarmerInteraction?,
            ),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        interactionRepositoryProvider.overrideWithValue(leads),
        if (admin) ...[
          currentUserProvider.overrideWithValue(MockSeedData.superAdminUser),
          teamProvider.overrideWith(
            (_) => SavedNotifier(
              SavedReplies(folder: () async => null),
              () async => MockSeedData.executives,
            ),
          ),
        ],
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
}

Finder _field(String label) => find.widgetWithText(TextField, label);

Future<void> _fill(WidgetTester tester) async {
  await tester.enterText(_field('Farmer name'), 'Ravi');
  await tester.enterText(_field('Mobile number'), '9876543210');
  await tester.enterText(_field('Where is the land?'), 'Kadthal');
  await tester.enterText(_field('Acres'), '3.5');
  await tester.tap(find.text('Cotton'));
  await tester.tap(find.text('2 weeks'));
  await tester.tap(find.text('Ready to onboard'));
  await tester.pump();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('ready farmers come first and search finds by number',
      (tester) async {
    await _pump(tester, _Leads());
    expect(find.text('3 leads'), findsOneWidget);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Lakshmi Devi'), lessThan(top('Manjunath Gowda')));

    await tester.enterText(find.byType(TextField), '10002');
    await tester.pumpAndSettle();
    expect(find.text('Manjunath Gowda'), findsOneWidget);
    expect(find.text('Lakshmi Devi'), findsNothing);

    await tester.enterText(find.byType(TextField), 'nobody');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Lakshmi Devi'), findsOneWidget);
  });

  testWidgets('a lead is saved once, also after a failed try', (tester) async {
    final leads = _Leads()..failures = 1;
    await _pump(tester, leads);
    await tester.tap(find.text('Add a lead'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save lead'));
    await tester.pumpAndSettle();
    expect(find.text('7 answers still needed'), findsOneWidget);
    expect(find.text('Choose one'), findsNWidgets(2));
    expect(leads.keys, isEmpty);

    await _fill(tester);
    await tester.tap(find.text('Save lead'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Your answers are kept'), findsOneWidget);

    await tester.tap(find.text('Save lead'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(leads.keys, hasLength(2));
    expect(leads.keys.toSet(), hasLength(1));
    expect(leads.keys.first, isNotEmpty);
    expect(leads.created.single.status, InteractionStatus.readyToOnboard);
    // Back on the list, which already has it.
    expect(find.text('Ravi'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('leaving a new lead keeps what was typed', (tester) async {
    await _pump(tester, _Leads());
    await tester.tap(find.text('Add a lead'));
    await tester.pumpAndSettle();
    await tester.enterText(_field('Farmer name'), 'Ravi');
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add a lead'));
    await tester.pumpAndSettle();
    expect(find.text('Ravi'), findsOneWidget);
    await tester.tap(find.text('Start again'));
    await tester.pump();
    expect(find.text('Ravi'), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('a link to a lead opens that lead, not an empty form',
      (tester) async {
    await _pump(tester, _Leads(), at: '${AppRoutes.interactions}/lead-1');
    expect(find.text('Edit lead'), findsOneWidget);
    // A crop that is not in the list is kept as it was written.
    expect(find.text('Dragon fruit'), findsOneWidget);
    expect(find.text('Save changes'), findsOneWidget);

    await _pump(tester, _Leads(), at: '${AppRoutes.interactions}/gone');
    expect(find.text('No leads found'), findsOneWidget);
  });

  testWidgets('an admin sees the leads of the team, and who added them',
      (tester) async {
    await _pump(tester, _Leads(me: 'admin-1'), admin: true);
    expect(find.text('5 leads'), findsOneWidget);
    final names = {for (final e in MockSeedData.executives) e.id: e.name};
    expect(find.text('Added by ${names['exec-1']}'), findsNWidgets(3));
    expect(find.text('Added by ${names['exec-2']}'), findsNWidgets(2));

    // One person's leads only.
    await tester.tap(find.byTooltip('Who added it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(names['exec-2']!).last);
    await tester.pumpAndSettle();
    expect(find.text('${names['exec-2']} · 2 leads'), findsOneWidget);
    expect(find.text('Savitri Bai'), findsOneWidget);
    expect(find.text('Lakshmi Devi'), findsNothing);

    // Theirs to read and to call about, not to change.
    await tester.tap(find.text('Basavaraj Patil'));
    await tester.pumpAndSettle();
    expect(find.text('Call after the maize is sold.'), findsOneWidget);
    expect(find.text('Call'), findsOneWidget);
    expect(find.text('Save changes'), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('an admin adds a lead, and can change it', (tester) async {
    final leads = _Leads(me: 'admin-1');
    await _pump(tester, leads, admin: true);
    await tester.tap(find.text('Add a lead'));
    await tester.pumpAndSettle();
    await _fill(tester);
    await tester.tap(find.text('Save lead'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(leads.created, hasLength(1));
    expect(find.text('6 leads'), findsOneWidget);
    expect(find.text('Added by you'), findsOneWidget);
    await tester.tap(find.text('Ravi'));
    await tester.pumpAndSettle();
    expect(find.text('Save changes'), findsOneWidget);
  });

  testWidgets('a server that does not let admins in yet says so',
      (tester) async {
    final no = ApiException('Executive access required', statusCode: 403);
    await _pump(
      tester,
      _Leads(me: 'admin-1', refused: no),
      admin: true,
    );
    expect(
      find.text('Leads for admins are not switched on yet'),
      findsOneWidget,
    );
  });

  test('admins and executives both open leads', () {
    for (final user in [MockSeedData.superAdminUser, MockSeedData.executiveUser]) {
      for (final at in [
        AppRoutes.interactions,
        AppRoutes.interactionNew,
        AppRoutes.leadsOf('exec-1'),
      ]) {
        final session = AuthSession(token: 't', user: user);
        expect(redirectFor(at, AsyncValue.data(session)), isNull);
      }
    }
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets("an admin's leads fit a small phone ($locale)", (tester) async {
      for (final at in ['', '/lead-5']) {
        await _pump(
          tester,
          _Leads(me: 'admin-1'),
          at: '${AppRoutes.interactions}$at',
          size: const Size(320, 640),
          scale: 1.3,
          locale: locale,
          admin: true,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('leads fit a small phone with large text ($locale)',
        (tester) async {
      for (final at in ['', '/new', '/lead-1']) {
        await _pump(
          tester,
          _Leads(),
          at: '${AppRoutes.interactions}$at',
          size: const Size(320, 640),
          scale: 1.3,
          locale: locale,
        );
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -1500),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
