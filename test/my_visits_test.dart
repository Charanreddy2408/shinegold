import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_farm_datasource.dart';
import 'package:shine_gold/data/datasources/mock/mock_visit_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/pending_visit.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/models/visit.dart';
import 'package:shine_gold/data/models/visit_form.dart';
import 'package:shine_gold/data/repositories/farm_repository.dart';
import 'package:shine_gold/data/repositories/visit_repository.dart';
import 'package:shine_gold/features/executive/my_visits/my_visits_screen.dart';
import 'package:shine_gold/features/visits/presentation/visit_report_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';
import 'package:shine_gold/shared/services/offline_visit_store.dart';
import 'package:shine_gold/shared/utils/visit_report_pdf.dart';

const _user = User(
  id: 'e1',
  employeeId: 'EXEC001',
  name: 'Ravi',
  mobile: '9988776655',
  role: UserRole.executive,
);

const _longName = 'శ్రీ వెంకట నరసింహమూర్తి రెడ్డి గారి పెద్ద పనస తోట';

Visit _visit(
  String id,
  String farm,
  DateTime start, {
  VisitStatus status = VisitStatus.completed,
  List<FormAnswerDisplay> answers = const [],
}) =>
    Visit(
      id: id,
      farmId: farm,
      farmName: farm,
      executiveId: 'e1',
      executiveName: 'Ravi',
      startedAt: start,
      endedAt: status == VisitStatus.completed
          ? start.add(const Duration(minutes: 70))
          : null,
      status: status,
      photoCount: 3,
      formAnswers: answers,
      textNote: 'Two trees need water',
    );

class _Visits extends VisitRepository {
  _Visits(this.visits)
      : super(MockVisitDataSource(MockFarmDataSource()));

  final List<Visit> visits;

  @override
  Future<List<Visit>> getMyVisits(String executiveId, VisitFilter f) async =>
      visits;

  @override
  Future<Visit?> getVisitById(String visitId) async =>
      visits.where((v) => v.id == visitId).firstOrNull;

  @override
  Future<VisitFormContext> getVisitFormContext(String visitId) async =>
      throw Exception('no form');
}

Future<void> _pump(
  WidgetTester tester,
  List<Visit> visits, {
  String start = '/',
  double width = 360,
  double scale = 1,
  Locale locale = const Locale('en'),
}) async {
  tester.view
    ..physicalSize = Size(width, 760)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: start,
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(body: MyVisitsScreen()),
      ),
      GoRoute(
        path: '/visit/:id',
        builder: (_, s) => VisitReportScreen(visitId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/farm/:id',
        builder: (_, s) => Text('farm ${s.pathParameters['id']}'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWithValue(_user),
        visitRepositoryProvider.overrideWithValue(_Visits(visits)),
        farmRepositoryProvider
            .overrideWithValue(FarmRepository(MockFarmDataSource())),
        savedRepliesProvider
            .overrideWithValue(SavedReplies(folder: () async => null)),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 760),
          textScaler: TextScaler.linear(scale),
        ),
        child: MaterialApp.router(
          useInheritedMediaQuery: true,
          theme: AppTheme.forLocale(locale),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final now = DateTime.now();
  final noon = DateTime(now.year, now.month, now.day, 12);
  final visits = [
    _visit('v3', 'Old Farm', noon.subtract(const Duration(days: 10))),
    _visit('v1', 'New Farm', noon),
    _visit('v2', 'Day Before', noon.subtract(const Duration(days: 1))),
    _visit(
      'v4',
      'Open Farm',
      noon.add(const Duration(hours: 1)),
      status: VisitStatus.ongoing,
    ),
  ];

  testWidgets('visits are grouped by day, newest first', (tester) async {
    await _pump(tester, visits);
    expect(find.text('4 visits'), findsOneWidget);
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('Today'), lessThan(y('Open Farm')));
    expect(y('Open Farm'), lessThan(y('New Farm')));
    expect(y('New Farm'), lessThan(y('Yesterday')));
    expect(y('Yesterday'), lessThan(y('Day Before')));
  });

  testWidgets('search and filter work without the server', (tester) async {
    await _pump(tester, visits);
    await tester.enterText(find.byType(TextField), 'day');
    await tester.pumpAndSettle();
    expect(find.text('Day Before'), findsOneWidget);
    expect(find.text('New Farm'), findsNothing);

    await tester.enterText(find.byType(TextField), 'nothing');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('New Farm'), findsOneWidget);

    await tester.tap(find.text('Ongoing 1'));
    await tester.pumpAndSettle();
    expect(find.text('Open Farm'), findsOneWidget);
    expect(find.text('New Farm'), findsNothing);
  });

  testWidgets('a finished visit opens its report, an open one its farm',
      (tester) async {
    await _pump(tester, visits);
    await tester.tap(find.text('New Farm'));
    await tester.pumpAndSettle();
    expect(find.text('Two trees need water'), findsOneWidget);
    expect(find.text('Share PDF'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Farm'));
    await tester.pumpAndSettle();
    expect(find.text('farm Open Farm'), findsOneWidget);
  });

  testWidgets('no visits yet says what to do', (tester) async {
    await _pump(tester, const []);
    expect(find.text('No visits yet'), findsOneWidget);
    expect(find.text('Farms to visit'), findsOneWidget);
  });

  testWidgets('visits still on the phone are on top with one Send now',
      (tester) async {
    await tester.runAsync(
      () => OfflineVisitStore.instance.enqueue(
        PendingVisit(
          localId: 'p1',
          farmId: 'f',
          farmName: 'Waiting Farm',
          checkinLat: 0,
          checkinLng: 0,
          checkinAt: noon,
          checkoutLat: 0,
          checkoutLng: 0,
          checkoutAt: noon,
          lastError: 'This farm belongs to someone else now.',
        ),
      ),
    );
    addTearDown(
      () => tester.runAsync(() => OfflineVisitStore.instance.remove('p1')),
    );
    await _pump(tester, visits);
    expect(find.text('5 visits'), findsOneWidget);
    expect(find.text('1 visit waiting to be sent'), findsOneWidget);
    expect(find.text('This farm belongs to someone else now.'), findsOneWidget);
    expect(find.text('Send now'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Waiting Farm')).dy,
      lessThan(tester.getTopLeft(find.text('Today').last).dy),
    );
  });

  testWidgets('fits 320 wide with large Telugu text', (tester) async {
    await _pump(
      tester,
      [
        _visit(
          'v1',
          _longName,
          noon,
          answers: const [
            FormAnswerDisplay(
              questionKey: 'q',
              questionLabel: 'General Health Assessment of Trees',
              questionType: FormQuestionType.singleChoice,
              answer: 'Good',
            ),
          ],
        ),
      ],
      width: 320,
      scale: 1.3,
      locale: const Locale('te'),
    );
    await tester.tap(find.text(_longName));
    await tester.pumpAndSettle();
    expect(find.text('Good'), findsOneWidget);
  });

  testWidgets('a visit that is not there offers another try', (tester) async {
    await _pump(tester, const [], start: '/visit/gone');
    expect(find.text('This visit report was not found.'), findsOneWidget);
    expect(find.text('Share PDF'), findsNothing);
  });

  testWidgets('the PDF is made with a Telugu farm name', (tester) async {
    final bytes = await tester.runAsync(
      () => VisitReportPdf.build(
        visit: _visit(
          'v1',
          _longName,
          noon,
          answers: const [
            FormAnswerDisplay(
              questionKey: 'q',
              questionLabel: 'Trees',
              questionType: FormQuestionType.text,
              answer: 'చెట్లు బాగున్నాయి · ಮರಗಳು ಚೆನ್ನಾಗಿವೆ',
            ),
          ],
        ),
      ),
    );
    expect(String.fromCharCodes(bytes!.take(5)), '%PDF-');
    const out = String.fromEnvironment('pdf');
    if (out.isNotEmpty) File(out).writeAsBytesSync(bytes);
  });
}
