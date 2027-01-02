import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/features/executive/checkin/recorded_time.dart';
import 'package:shine_gold/shared/widgets/shine_toast.dart';
import 'package:shine_gold/data/datasources/mock/mock_farm_datasource.dart';
import 'package:shine_gold/data/datasources/mock/mock_seed_data.dart';
import 'package:shine_gold/data/datasources/mock/mock_visit_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/farm.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/models/visit.dart';
import 'package:shine_gold/data/models/visit_form.dart';
import 'package:shine_gold/features/visits/presentation/widgets/dynamic_visit_form.dart';
import 'package:shine_gold/data/repositories/farm_repository.dart';
import 'package:shine_gold/data/repositories/visit_repository.dart';
import 'package:shine_gold/features/executive/checkin/checkin_screen.dart';
import 'package:shine_gold/features/executive/checkin/voice_recorder.dart';
import 'package:shine_gold/features/executive/checkin/voice_wave.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/services/answers_draft.dart';
import 'package:shine_gold/shared/widgets/choice_row.dart';

const _user = User(
  id: 'e1',
  employeeId: 'EXEC001',
  name: 'Ravi',
  mobile: '9988776655',
  role: UserRole.executive,
);

const _template = VisitFormTemplate(
  id: 't',
  name: 'Visit',
  questions: [
    FormQuestion(
      id: '1',
      questionKey: 'tree_health',
      label: 'General Health Assessment of Trees',
      questionType: FormQuestionType.singleChoice,
      sortOrder: 1,
      isRequired: true,
      options: [
        FormQuestionOption(id: 'a', value: 'good', label: 'Good'),
        FormQuestionOption(id: 'b', value: 'poor', label: 'Poor'),
      ],
    ),
    FormQuestion(
      id: '2',
      questionKey: 'adoption',
      label: 'Farmer Adoption',
      questionType: FormQuestionType.ratingScale,
      sortOrder: 2,
      isRequired: true,
      config: {'min': 1, 'max': 5, 'min_label': 'Low', 'max_label': 'High'},
    ),
    FormQuestion(
      id: '3',
      questionKey: 'infra',
      label: 'Farm Infrastructure Condition',
      questionType: FormQuestionType.matrix,
      sortOrder: 3,
      isRequired: true,
      config: {
        'rows': [
          {'key': 'r1', 'label': 'Irrigation System Functionality'},
          {'key': 'r2', 'label': 'Field Fencing/Boundary Integrity'},
        ],
        'columns': [
          {'key': 'fair', 'label': 'Fair'},
          {'key': 'excellent', 'label': 'Excellent'},
        ],
      },
    ),
    FormQuestion(
      id: '4',
      questionKey: 'action_plan',
      label: 'Action plan',
      questionType: FormQuestionType.textarea,
      sortOrder: 4,
    ),
  ],
);

const _done = {
  'tree_health': 'good',
  'adoption': '4',
  'infra': {'r1': 'fair', 'r2': 'excellent'},
};

class _Farms extends FarmRepository {
  _Farms() : super(MockFarmDataSource());

  @override
  Future<Farm?> getFarmById(String id) async => MockSeedData.farms.first;
}

class _Visits extends VisitRepository {
  _Visits() : super(MockVisitDataSource(MockFarmDataSource()));

  int started = 0;
  final cancelled = <String>[];
  final sent = <List<FormAnswerEntry>>[];
  Object? startError;
  Object? formError;

  @override
  Future<Visit?> getOngoingVisit(String executiveId) async => null;

  @override
  Future<Visit> startVisit({
    required String farmId,
    required String farmName,
    required String executiveId,
    required String executiveName,
    required double latitude,
    required double longitude,
    String? actionKey,
  }) async {
    if (startError != null) throw startError!;
    started++;
    return Visit(
      id: 'v$started',
      farmId: farmId,
      farmName: farmName,
      executiveId: executiveId,
      executiveName: executiveName,
      startedAt: DateTime.now(),
      status: VisitStatus.ongoing,
      latitude: latitude,
      longitude: longitude,
    );
  }

  @override
  Future<VisitFormContext> getVisitFormContext(String visitId) async {
    final error = formError;
    formError = null;
    if (error != null) throw error;
    return VisitFormContext(
      template: _template,
      prefill: VisitFormPrefill(
        executiveName: 'Ravi',
        visitDate: '2026-12-31',
        farmerContactName: 'శ్రీ వెంకట నరసింహమూర్తి రెడ్డి',
        checkinTime: DateTime(2026, 12, 31, 9, 30),
      ),
    );
  }

  @override
  Future<void> saveVisitForm({
    required String visitId,
    List<FormAnswerEntry>? formAnswers,
    List<String>? photoPaths,
    String? voiceNotePath,
    int? voiceNoteDurationSeconds,
    double? capturedLat,
    double? capturedLng,
  }) async {}

  @override
  Future<Visit> submitVisit({
    required String visitId,
    required List<String> photos,
    required double checkoutLat,
    required double checkoutLng,
    String? voiceNotePath,
    String? textNote,
    Map<String, String>? mcqAnswers,
    List<FormAnswerEntry>? formAnswers,
    FarmHealthStatus? condition,
  }) async {
    sent.add(formAnswers!);
    return MockSeedData.visits.first;
  }

  @override
  Future<Visit> cancelVisit(String visitId) async {
    cancelled.add(visitId);
    return MockSeedData.visits.first;
  }
}

Future<_Visits> _open(
  WidgetTester tester, {
  Map<String, dynamic> saved = const {},
  Size size = const Size(360, 800),
  double scale = 1,
  Locale locale = const Locale('en'),
  _Visits? visits,
}) async {
  SharedPreferences.setMockInitialValues({});
  await AnswersDraft.visit(userId: 'e1', farmId: 'f').save(saved);
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  final repository = visits ?? _Visits();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/checkin/f'),
            child: const Text('open'),
          ),
        ),
      ),
      GoRoute(
        path: '/checkin/:farmId',
        builder: (_, __) => const CheckinScreen(farmId: 'f'),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(_user),
        farmRepositoryProvider.overrideWithValue(_Farms()),
        visitRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.forLocale(locale),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return repository;
}

void main() {
  testWidgets('opening the page starts one visit', (tester) async {
    final visits = await _open(tester);
    expect(visits.started, 1);
    expect(find.textContaining('Step 1 of 3'), findsOneWidget);
    expect(find.textContaining('Started 9:30'), findsOneWidget);
  });

  testWidgets('a rating has no answer until one is tapped', (tester) async {
    await _open(tester);
    final choices = tester.widgetList<ShineChoice>(find.byType(ShineChoice));
    expect(choices.where((c) => c.selected), isEmpty);
  });

  testWidgets('no pest and a pest are never both ticked', (tester) async {
    var given = <String, dynamic>{};
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Material(
          child: StatefulBuilder(
            builder: (_, set) => DynamicVisitForm(
              answers: given,
              onChanged: (next) => set(() => given = next),
              template: const VisitFormTemplate(
                id: 't',
                name: 'Visit',
                questions: [
                  FormQuestion(
                    id: '1',
                    questionKey: 'pests',
                    label: 'Pests',
                    questionType: FormQuestionType.multiChoice,
                    sortOrder: 1,
                    options: [
                      FormQuestionOption(id: 'a', value: 'rust', label: 'Rust'),
                      FormQuestionOption(
                        id: 'b',
                        value: 'aphids',
                        label: 'Aphids',
                      ),
                      FormQuestionOption(
                        id: 'c',
                        value: 'no_major_issues',
                        label: 'None',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    for (final (tap, expected) in [
      ('Rust', ['rust']),
      ('Aphids', ['rust', 'aphids']),
      ('None', ['no_major_issues']),
      ('Rust', ['rust']),
    ]) {
      await tester.tap(find.text(tap));
      await tester.pump();
      expect(given['pests'], expected);
    }
  });

  testWidgets('a missing answer is shown and scrolled to', (tester) async {
    await _open(tester, size: const Size(360, 560));
    await tester.tap(find.text('Good'));
    await tester.pump();
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -900),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next: photos'));
    await tester.pumpAndSettle();
    expect(find.text('2 answers still needed'), findsOneWidget);
    expect(find.textContaining('Step 1 of 3'), findsOneWidget);
    final card = tester.getTopLeft(find.text('Farmer Adoption'));
    expect(card.dy, inInclusiveRange(0, 400));
    expect(card.dx, lessThan(60), reason: 'the page moved sideways');
  });

  testWidgets('back goes one step, then leaves with an Undo', (tester) async {
    final visits = await _open(tester, saved: _done);
    await tester.tap(find.text('Next: photos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Step 2 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Step 1 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(visits.cancelled, ['v1']);

    // Undo starts it again with every answer in place.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Step 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Next: photos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Step 2 of 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    // Once the offer has passed nothing is left of it.
    await tester.pump(undoWindow);
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    expect(
      await AnswersDraft.visit(userId: 'e1', farmId: 'f').load(),
      isEmpty,
    );
  });

  testWidgets('leaving with nothing filled in does not ask', (tester) async {
    final visits = await _open(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(visits.cancelled, ['v1']);
  });

  testWidgets('earlier answers come back, are reviewed and sent',
      (tester) async {
    final visits = await _open(tester, saved: _done);
    expect(find.text('Your earlier answers are back.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 4));
    await tester.tap(find.text('Next: photos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next: check and send'));
    await tester.pumpAndSettle();
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Not answered'), findsOneWidget);

    await tester.tap(find.text('Send visit'));
    await tester.tap(find.text('Send visit'));
    await tester.pumpAndSettle();
    expect(visits.sent, hasLength(1));
    expect(visits.sent.single.map((a) => a.questionKey), _done.keys);
    expect(find.text('open'), findsOneWidget);
    expect(visits.cancelled, isEmpty);
  });

  testWidgets('trying again after the questions fail keeps the same visit',
      (tester) async {
    final visits = _Visits()..formError = Exception('broken');
    await _open(tester, visits: visits);
    expect(find.textContaining('Step 1 of 3'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Step 1 of 3'), findsOneWidget);
    expect(visits.started, 1);
  });

  for (final language in ['en', 'te', 'kn']) {
    testWidgets('all steps fit a small phone with large text in $language',
        (tester) async {
      await _open(
        tester,
        saved: _done,
        size: const Size(320, 640),
        scale: 1.3,
        locale: Locale(language),
      );
      final l10n = lookupAppLocalizations(Locale(language));
      for (final next in [l10n.continueToMedia, l10n.reviewAndSubmit]) {
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle(const Duration(seconds: 4));
        await tester.tap(find.text(next));
        await tester.pumpAndSettle();
      }
      expect(find.text(l10n.submitVisit), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the screen stays on while a voice note is recorded',
      (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final awake = <bool>[];
    const toggle = 'dev.flutter.pigeon.wakelock_plus_platform_interface'
        '.WakelockPlusApi.toggle';
    messenger.setMockMessageHandler(toggle, (message) async {
      // Its last byte is the answer to "on?": 1 for yes, 2 for no.
      awake.add(message!.getUint8(message.lengthInBytes - 1) == 1);
      return const StandardMessageCodec().encodeMessage([null]);
    });
    const recorder = MethodChannel('com.llfbandit.record/messages');
    messenger.setMockMethodCallHandler(
      recorder,
      (call) async => switch (call.method) {
        'hasPermission' => true,
        'stop' => '',
        _ => null,
      },
    );
    addTearDown(() {
      messenger
        ..setMockMessageHandler(toggle, null)
        ..setMockMethodCallHandler(recorder, null);
    });

    await _open(tester, saved: _done);
    await tester.tap(find.text('Next: photos'));
    await tester.pumpAndSettle();
    Future<void> beat() async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    awake.clear();
    await tester.tap(find.byTooltip('Record audio'));
    await beat();
    expect(find.byTooltip('Stop recording'), findsOneWidget);
    expect(awake.last, isTrue);
    await tester.tap(find.byTooltip('Stop recording'));
    await beat();
    expect(awake.last, isFalse);

    // Left in the middle of a recording, it is let go as well.
    await tester.tap(find.byTooltip('Record audio'));
    await beat();
    expect(awake.last, isTrue);
    await tester.pumpWidget(const SizedBox());
    expect(awake.last, isFalse);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the recorder says what it is doing', (tester) async {
    final loudness = Loudness();
    addTearDown(loudness.dispose);
    var goesOn = 0;
    Widget recorder({
      required bool on,
      Duration? saved,
      bool paused = false,
    }) =>
        MaterialApp(
          theme: AppTheme.app,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VoiceRecorder(
              recording: on,
              paused: paused,
              onContinue: () => goesOn++,
              elapsed: const Duration(seconds: 65),
              loudness: loudness,
              saved: saved,
              max: const Duration(seconds: 150),
              onToggle: () {},
            ),
          ),
        );
    await tester.pumpWidget(recorder(on: true));
    expect(find.text('1:05 / 2:30'), findsOneWidget);
    expect(find.byTooltip('Stop recording'), findsOneWidget);
    expect(find.byType(VoiceWave), findsOneWidget);
    for (final decibels in [-160.0, -25.0, 0.0, double.negativeInfinity]) {
      loudness.hear(decibels);
      await tester.pump(VoiceWave.beat);
    }
    expect(loudness.heard, [0, 0.5, 1, 0]);
    await tester.pumpWidget(recorder(on: true, paused: true));
    expect(find.text('Paused'), findsOneWidget);
    expect(find.textContaining('such as for a call'), findsOneWidget);
    expect(find.byType(VoiceWave), findsNothing);
    await tester.tap(find.text('Continue recording'));
    expect(goesOn, 1);
    await tester
        .pumpWidget(recorder(on: false, saved: const Duration(seconds: 65)));
    expect(find.textContaining('Saved, 1:05'), findsOneWidget);
    expect(find.byType(VoiceWave), findsNothing);
  });

  test('only seconds that are really recorded count', () {
    final start = DateTime(2027, 1, 2, 9);
    DateTime after(int seconds) => start.add(Duration(seconds: seconds));
    final time = RecordedTime()..start(start);
    time.hold(after(12));
    expect(time.running, isFalse);
    expect(time.at(after(60)), const Duration(seconds: 12));
    time
      ..goOn(after(60))
      ..goOn(after(70));
    expect(time.at(after(168)), const Duration(seconds: 120));
    time.start(after(200));
    expect(time.at(after(201)), const Duration(seconds: 1));
  });

  test('answers older than a day are not brought back', () async {
    SharedPreferences.setMockInitialValues({});
    final draft = AnswersDraft.visit(userId: 'e1', farmId: 'f');
    await draft.save(_done);
    expect(await draft.load(), _done);
    expect(
      await draft.load(now: DateTime.now().add(const Duration(days: 2))),
      isEmpty,
    );
    expect(await draft.load(), isEmpty);
  });
}
