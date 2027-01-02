import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_farm_datasource.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/farm.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/data/repositories/farm_repository.dart';
import 'package:shine_gold/features/executive/onboard_farm/onboard_farm_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/back_home_provider.dart';
import 'package:shine_gold/shared/providers/executive_tab_provider.dart';
import 'package:shine_gold/shared/providers/repository_providers.dart';
import 'package:shine_gold/shared/services/answers_draft.dart';

const _user = User(
  id: 'e1',
  employeeId: 'EXEC001',
  name: 'Ravi',
  mobile: '9988776655',
  role: UserRole.executive,
);

class _Farms extends FarmRepository {
  _Farms() : super(MockFarmDataSource());

  final keys = <String?>[];
  OnboardFarmRequest? sent;
  bool fail = true;

  @override
  Future<Farm> onboardFarm(
    OnboardFarmRequest request,
    String executiveId,
    String executiveName, {
    List<String>? uploadedPhotoUrls,
    String? actionKey,
  }) async {
    keys.add(actionKey);
    sent = request;
    if (fail) throw Exception('No signal');
    return super.onboardFarm(request, executiveId, executiveName);
  }
}

void main() {
  testWidgets('a kept form is finished, and a retry sends the same key',
      (tester) async {
    tester.view.physicalSize = const Size(360, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Map pictures cannot be fetched in a test. Everything else must be clean.
    final report = FlutterError.onError!;
    FlutterError.onError = (details) {
      if (!'${details.exception}'.contains('openstreetmap')) report(details);
    };
    addTearDown(() => FlutterError.onError = report);
    SharedPreferences.setMockInitialValues({});
    final draft = AnswersDraft.newFarm(userId: 'e1');
    await draft.save({
      'text': {'name': 'Lakshmi Farm', 'crop': 'Jackfruit'},
      'land': [
        [17.0, 78.0],
        [17.0, 78.002],
        [17.002, 78.002],
      ],
      'harvest_type': 'fruit',
      'harvest_date':
          DateTime.now().add(const Duration(days: 30)).toIso8601String(),
      'action_key': 'k1',
    });
    final farms = _Farms();
    late WidgetRef back;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWithValue(_user),
          farmRepositoryProvider.overrideWithValue(farms),
          executiveTabIndexProvider.overrideWith((_) => 3),
        ],
        child: MaterialApp(
          theme: AppTheme.app,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Consumer(
            builder: (context, ref, child) {
              back = ref;
              ref.watch(onboardUsesBackProvider);
              return child!;
            },
            child: const OnboardFarmScreen(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('We kept what you filled in earlier.'), findsOneWidget);
    Future<void> tap(String text) async {
      await tester.tap(find.text(text).last);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> type(String label, String text) =>
        tester.enterText(find.widgetWithText(TextField, label), text);

    // On the first step back leaves the form, and after it goes one step back.
    expect(back.read(onboardUsesBackProvider), isFalse);
    await tap('Next: crop');
    expect(back.read(onboardUsesBackProvider), isTrue);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(back.read(onboardUsesBackProvider), isFalse);
    expect(find.text('Lakshmi Farm'), findsOneWidget);
    await tap('Next: crop');
    await tap('Next: farmer');
    expect(find.text('Enter the acres'), findsOneWidget);
    await type('Total acres', '4.5');
    await type('Number of plants', '200');
    await tap('Next: farmer');
    await type('Farmer name', 'Lakshmi');
    await type('Mobile number', '9876543210');
    await type('Aadhaar number', '123456789012');
    expect(find.text('1234 5678 9012'), findsOneWidget);
    await type('Age', '45');
    await tap('Save farm');
    expect(find.text('Choose the gender'), findsOneWidget);
    expect(farms.keys, isEmpty);

    await tap('Female');
    await tap('Save farm');
    expect(find.textContaining('The farm is not saved yet.'), findsOneWidget);
    final kept = await draft.load();
    expect(kept['action_key'], 'k1');
    expect('$kept', isNot(contains('9012')));

    farms.fail = false;
    await tap('Save farm');
    await tester.pump(const Duration(seconds: 2));
    expect(farms.keys, ['k1', 'k1']);
    expect(farms.sent!.farmerAadhar, '123456789012');
    expect(find.text('Lakshmi Farm is added'), findsOneWidget);
    expect(await draft.load(), isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    FlutterError.onError = report;
  });
}
