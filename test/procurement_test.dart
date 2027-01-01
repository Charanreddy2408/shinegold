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
import 'package:shine_gold/data/datasources/mock/mock_procurement_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/pickup.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/features/procurement/pickup_screen.dart';
import 'package:shine_gold/features/procurement/procurement_screen.dart';
import 'package:shine_gold/features/procurement/rates_screen.dart';
import 'package:shine_gold/features/procurement/weigh/weigh_answers.dart';
import 'package:shine_gold/features/procurement/weigh/weigh_screen.dart';
import 'package:shine_gold/features/procurement/widgets/signature_pad.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/motion/rolling_number.dart';
import 'package:shine_gold/shared/motion/slide_to_confirm.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/procurement_data.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';
import 'package:shine_gold/shared/services/weigh_outbox.dart';

/// Procurement on a server that can lose the signal or say no.
class _Source extends MockProcurementDataSource {
  Object? fails;
  Object? listFails;
  final keys = <String>[];

  void _try() {
    if (fails != null) throw fails!;
  }

  @override
  Future<List<Pickup>> list() async {
    if (listFails != null) throw listFails!;
    return super.list();
  }

  @override
  Future<void> weigh(
    String id,
    Weighing weighing, {
    required String actionKey,
  }) async {
    keys.add(actionKey);
    _try();
    await super.weigh(id, weighing, actionKey: actionKey);
  }

  @override
  Future<void> pay(
    String id,
    String reference, {
    required String actionKey,
  }) async {
    keys.add(actionKey);
    _try();
    await super.pay(id, reference, actionKey: actionKey);
  }
}

final _noSignal = DioException(
  requestOptions: RequestOptions(),
  type: DioExceptionType.connectionError,
);

List<Override> _app(_Source source, UserRole role) => [
      procurementSourceProvider.overrideWithValue(source),
      currentUserProvider.overrideWithValue(
        User(id: 'u1', employeeId: 'E1', name: 'Asha', role: role),
      ),
      savedRepliesProvider
          .overrideWithValue(SavedReplies(folder: () async => null)),
    ];

Future<void> _pump(
  WidgetTester tester,
  _Source source,
  String at, {
  UserRole role = UserRole.executive,
  Size size = const Size(400, 1800),
  double scale = 1,
  String language = 'en',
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
        path: AppRoutes.procurement,
        builder: (_, __) => const ProcurementScreen(),
        routes: [
          GoRoute(path: 'rates', builder: (_, __) => const RatesScreen()),
          GoRoute(
            path: ':id',
            builder: (_, s) => PickupScreen(id: s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'weigh',
                builder: (_, s) => WeighScreen(id: s.pathParameters['id']!),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  final locale = Locale(language);
  await tester.pumpWidget(
    ProviderScope(
      overrides: _app(source, role),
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

Future<void> _addCrate(WidgetTester tester, String kg) async {
  await tester.enterText(find.byType(TextField).first, kg);
  await tester.tap(find.text('Add crate'));
  await tester.pumpAndSettle();
}

/// A sum whose digits roll, each a text of its own.
Finder _rolled(String sum) =>
    find.byWidgetPredicate((w) => w is RollingNumber && w.text == sum);

Future<void> _slide(WidgetTester tester) async {
  final slide = find.byType(SlideToConfirm);
  await tester.timedDragFrom(
    tester.getTopLeft(slide) + const Offset(30, 30),
    Offset(tester.getSize(slide).width, 0),
    const Duration(milliseconds: 500),
  );
  await tester.pumpAndSettle();
}

Future<void> _sign(WidgetTester tester) async {
  final pad = tester.getRect(find.byType(SignaturePad));
  final finger = await tester.startGesture(pad.topLeft + const Offset(40, 40));
  for (var i = 0; i < 12; i++) {
    await finger.moveBy(Offset(12, i.isEven ? 18 : -18));
  }
  await finger.up();
  await tester.pumpAndSettle();
}

Weighing _weighing({double cut = 0, int rate = 2300}) => Weighing(
      crates: const [
        Crate(gross: 26.5, tare: 1.5),
        Crate(gross: 25.1, tare: 1.5),
      ],
      grade: CropGrade.b,
      rate: rate,
      cut: cut,
      cutReason: cut > 0 ? CutReason.wet : null,
      signature: const Signature([
        [Offset(0.1, 0.2), Offset(0.5, 0.75)],
      ]),
      at: DateTime.utc(2027, 1, 1, 6),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the price', () {
    test('is for the crop alone, in whole rupees', () {
      expect(_weighing().netKg, 48.6);
      expect(_weighing().amount, 111800); // 48.6 x 23 = 1117.8
      expect(_weighing(cut: 5).amount, 106200); // 46.17 x 23 = 1061.91
      expect(_weighing(rate: 0).amount, 0);
    });

    test('forty crates do not end in a long fraction', () {
      final crates = List.filled(40, const Crate(gross: 25.1, tare: 1.6));
      expect(Weighing.netOf(crates), 940);
    });

    test('goes to the server and back unchanged', () {
      final back = Weighing.fromJson(_weighing(cut: 5).toJson());
      expect(back.amount, _weighing(cut: 5).amount);
      expect(back.cutReason, CutReason.wet);
      expect(back.signature!.strokes.first.last, const Offset(0.5, 0.75));
      expect(back.at.isAtSameMomentAs(_weighing().at), isTrue);
    });
  });

  test('whatever changes the price takes the signature away', () {
    const signed = Signature([
      [Offset.zero],
    ]);
    final answers = WeighAnswers()
      ..addCrate(26)
      ..choose(CropGrade.a);
    for (final change in <void Function()>[
      () => answers.addCrate(25),
      () => answers.removeCrate(0),
      () => answers.choose(CropGrade.b),
      () => answers.setCut(4),
      () => answers.because(CutReason.dirt),
    ]) {
      answers.signature = signed;
      change();
      expect(answers.signature, isNull);
    }
    answers.signature = signed;
    answers.choose(answers.grade!);
    expect(answers.signature, isNotNull, reason: 'nothing changed');
  });

  group('without signal', () {
    late _Source source;
    late ProviderContainer app;

    setUp(() async {
      source = _Source();
      app = ProviderContainer(
        overrides: _app(source, UserRole.executive),
      );
      await app.read(pickupsProvider.notifier).refresh();
    });
    tearDown(() => app.dispose());

    Pickup pickup() => app
        .read(pickupsProvider)
        .data!
        .firstWhere((p) => p.id == 'pickup-1048');

    test('a weighing waits on the phone and is sent once', () async {
      source.fails = _noSignal;
      final procurement = app.read(procurementProvider);
      expect(await procurement.weigh('pickup-1048', _weighing()), isFalse);
      expect(pickup().stage, PickupStage.weighed);
      expect(pickup().isUnsent, isTrue);
      expect(await WeighOutbox('u1').all(), hasLength(1));

      source.fails = null;
      await procurement.sendWaiting();
      expect(pickup().stage, PickupStage.weighed);
      expect(pickup().isUnsent, isFalse);
      expect(await WeighOutbox('u1').all(), isEmpty);
      expect(source.keys.toSet(), hasLength(1), reason: 'the same key twice');

      await procurement.sendWaiting();
      expect(source.keys, hasLength(2));
    });

    test('a late refusal keeps the weighing and says why', () async {
      source.fails = _noSignal;
      final procurement = app.read(procurementProvider);
      await procurement.weigh('pickup-1048', _weighing());
      source.fails = ApiException('The rate has changed.', statusCode: 409);
      await procurement.sendWaiting();
      expect(pickup().stage, PickupStage.planned);
      expect(pickup().refused!.$1.crates, hasLength(2));
      expect(pickup().refused!.$2, 'The rate has changed.');
      await procurement.sendWaiting();
      expect(source.keys, hasLength(2), reason: 'not asked over and over');
    });

    test('a refusal puts the pickup back and keeps nothing', () async {
      source.fails = ApiException('Already weighed', statusCode: 409);
      await expectLater(
        app.read(procurementProvider).weigh('pickup-1048', _weighing()),
        throwsA(isA<ApiException>()),
      );
      expect(pickup().stage, PickupStage.planned);
      expect(await WeighOutbox('u1').all(), isEmpty);
    });
  });

  testWidgets('a refused weighing is kept and can be sent again',
      (tester) async {
    final source = _Source();
    await WeighOutbox('u1').add(
      'pickup-1048',
      WaitingWeighing(_weighing(), 'k', refusal: 'The rate has changed.'),
    );
    await _pump(tester, source, '/procurement/pickup-1048');
    expect(find.textContaining('The rate has changed.'), findsOneWidget);
    await tester.tap(find.text('Start weighing'));
    await tester.pumpAndSettle();
    expect(find.text('2 crates'), findsNWidgets(2));
  });

  testWidgets('crates, grade, signature, slip', (tester) async {
    final source = _Source();
    await _pump(tester, source, '/procurement/pickup-1048/weigh');

    // Nothing on the truck yet, and a crate lighter than itself.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Weigh at least one crate'), findsOneWidget);
    await _addCrate(tester, '1');
    expect(find.textContaining('must weigh more'), findsOneWidget);

    await _addCrate(tester, '26.5');
    await _addCrate(tester, '25.1');
    expect(find.text('2 crates'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Remove crate 2'));
    await tester.pumpAndSettle();
    expect(find.text('1 crate'), findsNWidgets(2));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('2 crates'), findsNWidgets(2));

    // The last crate, typed but not added, still counts.
    await tester.tap(find.byTooltip('Remove crate 2'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '25.1');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a grade'), findsWidgets);
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(_rolled('₹1,118'), findsOneWidget);
    await tester.tap(find.byTooltip('Take off more'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a reason'), findsOneWidget);
    await tester.tap(find.text('Wet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save the weighing'));
    await tester.pumpAndSettle();
    expect(source.keys, isEmpty, reason: 'nobody has signed');
    await _sign(tester);
    await tester.tap(find.text('Save the weighing'));
    await tester.pumpAndSettle();
    expect(source.keys, hasLength(1));
    expect(find.textContaining('Signed by'), findsOneWidget);
    expect(find.text('Wet, 1%'), findsOneWidget);
    expect(find.text('Arrived at the store'), findsOneWidget);
  });

  testWidgets('crates typed earlier are still there', (tester) async {
    final source = _Source();
    await _pump(tester, source, '/procurement/pickup-1048/weigh');
    await _addCrate(tester, '26.5');
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, source, '/procurement/pickup-1048/weigh');
    expect(find.text('1 crate'), findsNWidgets(2));
    expect(find.text('Start again'), findsOneWidget);
  });

  testWidgets('only the office marks a load as paid', (tester) async {
    final source = _Source();
    await _pump(tester, source, '/procurement/pickup-1044');
    expect(find.text('Mark as paid'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await _pump(
      tester,
      source,
      '/procurement/pickup-1044',
      role: UserRole.superAdmin,
    );
    await tester.tap(find.text('Mark as paid'));
    await tester.pumpAndSettle();
    await _slide(tester);
    expect(find.text('Type the number'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'UTR 4471');
    // Neither the keyboard nor a tap gets round the slide.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.tap(find.byType(SlideToConfirm));
    await tester.pumpAndSettle();
    expect(source.keys, isEmpty);

    // The first try does not get through. The same payment is tried again.
    source.fails = _noSignal;
    await _slide(tester);
    source.fails = null;
    await _slide(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byType(SlideToConfirm), findsNothing);
    expect(source.keys, hasLength(2));
    expect(source.keys.toSet(), hasLength(1));
    expect(find.text('Reference UTR 4471'), findsOneWidget);
  });

  testWidgets('a server without procurement says so in plain words',
      (tester) async {
    final source = _Source()
      ..listFails = ApiException('Not Found', statusCode: 404);
    await _pump(tester, source, AppRoutes.procurement);
    expect(find.text('Procurement is not switched on yet'), findsOneWidget);
  });

  for (final language in ['te', 'kn']) {
    testWidgets('fits a small phone with large text in $language',
        (tester) async {
      for (final (at, role) in [
        (AppRoutes.procurement, UserRole.executive),
        ('/procurement/pickup-1048/weigh', UserRole.executive),
        ('/procurement/pickup-1048', UserRole.superAdmin),
        ('/procurement/pickup-1044', UserRole.superAdmin),
        ('/procurement/pickup-1041', UserRole.superAdmin),
        (AppRoutes.procurementRates, UserRole.superAdmin),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await _pump(
          tester,
          _Source(),
          at,
          role: role,
          size: const Size(320, 640),
          scale: 1.3,
          language: language,
        );
        expect(tester.takeException(), isNull, reason: at);
        await tester.dragFrom(const Offset(160, 400), const Offset(0, -900));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$at below');
      }
    });
  }
}
