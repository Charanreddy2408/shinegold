import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/farm.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/providers/location_provider.dart';
import 'package:shine_gold/shared/utils/farm_filters.dart';
import 'package:shine_gold/shared/utils/farm_narrow.dart';
import 'package:shine_gold/shared/utils/location_coords.dart';
import 'package:shine_gold/shared/widgets/farm_filter_sheet.dart';
import 'package:shine_gold/shared/widgets/shine_buttons.dart';

Farm _farm(
  String name, {
  double acres = 8,
  String crop = 'Mango',
  double lat = 0,
  double lng = 0,
  double? km,
}) =>
    Farm(
      id: name,
      name: name,
      location: 'Nashik',
      latitude: lat,
      longitude: lng,
      crop: crop,
      harvestDate: Farm.unsetHarvestDate,
      harvestType: '',
      totalAcres: acres,
      assignedExecutiveId: 'e',
      assignedExecutiveName: 'E',
      farmer: const Farmer(id: 'f', name: 'Ravi', mobile: '9988776655'),
      status: FarmVisitStatus.pending,
      distanceKm: km,
    );

class _Place extends LocationNotifier {
  _Place([LocationState? now]) {
    if (now != null) state = now;
  }

  var asked = 0;

  @override
  Future<void> requestLocation() async => asked++;
}

void main() {
  const here = FarmDistances(LocationCoords(latitude: 20, longitude: 73));
  // One degree of latitude is about 111 km.
  final farms = [
    _farm('Small', acres: 2, lat: 20.02, lng: 73),
    _farm('Middle', acres: 10, crop: 'mango ', lat: 20.2, lng: 73),
    _farm('Large', acres: 40, crop: 'Cotton', lat: 21, lng: 73),
    _farm('Unmeasured', acres: 0, crop: '', lat: 20.02, lng: 73),
    _farm('Nowhere', acres: 5, crop: 'Cotton'),
  ];
  Iterable<String> left(FarmNarrow narrow) =>
      farms.where((f) => narrow.matches(f, here)).map((f) => f.name);

  test('every size belongs to one step', () {
    for (final acres in [0.5, 4.99, 5.0, 9.99, 10.0, 24.0, 25.0, 25.01, 90.0]) {
      expect(FarmSize.values.where((s) => s.holds(acres)), hasLength(1));
    }
  });

  test('a farm is left out for what it does not say only when that is asked',
      () {
    expect(left(const FarmNarrow()), hasLength(5));
    expect(left(const FarmNarrow(size: FarmSize.under5)), ['Small']);
    expect(left(const FarmNarrow(size: FarmSize.from10to25)), ['Middle']);
    expect(left(const FarmNarrow(withinKm: 5)), ['Small', 'Unmeasured']);
    expect(
      left(const FarmNarrow(withinKm: 25)),
      ['Small', 'Middle', 'Unmeasured'],
    );
    expect(left(const FarmNarrow(crops: {'mango'})), ['Small', 'Middle']);
    expect(
      left(const FarmNarrow(crops: {'mango', 'cotton'}, withinKm: 50)),
      ['Small', 'Middle'],
    );
    // What the server said counts while the phone does not know.
    expect(const FarmDistances().km(_farm('x', km: 7)), 7);
  });

  test('crops are offered once each, and only those there are', () {
    expect(
      FarmNarrow.cropsOf(farms).map((c) => c.name),
      ['Cotton', 'Mango'],
    );
  });

  test('works together with the words and the chips', () {
    final query = FarmListQuery(
      text: 'nashik',
      filter: QuickFarmFilter.toVisit,
      order: SortOrder.nameAsc,
      now: DateTime(2027),
    );
    expect(
      query
          .narrowed(const FarmNarrow(crops: {'cotton'}), here)
          .run(farms)
          .map((f) => f.name),
      ['Large', 'Nowhere'],
    );
  });

  FarmFilters? chosen;
  Future<void> open(
    WidgetTester tester, {
    required _Place place,
    List<Farm>? list,
    FarmFilters now = (narrow: const FarmNarrow(), order: null),
    String locale = 'en',
    double textScale = 1,
    double width = 360,
  }) async {
    chosen = null;
    tester.view.physicalSize = Size(width, 1400);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final shown = list ?? farms;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          locationProvider.overrideWith((_) => place),
          currentUserProvider.overrideWithValue(null),
        ],
        child: MaterialApp(
          theme: AppTheme.app,
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => chosen = await showFarmFilters(
                  context,
                  now: now,
                  farms: shown,
                  count: (n) => shown
                      .where((f) => n.matches(f, const FarmDistances()))
                      .length,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('the button counts while choosing and gives back the choice',
      (tester) async {
    await open(
      tester,
      place: _Place(),
      list: [for (final f in farms) f.copyWith(distanceKm: 8)],
    );
    expect(find.text('Show 5 farms'), findsOneWidget);
    await tester.tap(find.text('Mango'));
    await tester.pumpAndSettle();
    expect(find.text('Show 2 farms'), findsOneWidget);
    await tester.tap(find.text('Cotton'));
    await tester.tap(find.text('Under 5'));
    await tester.pumpAndSettle();
    expect(find.text('Show 1 farm'), findsOneWidget);
    await tester.tap(find.text('Within 5 km'));
    await tester.pumpAndSettle();
    final button = tester.widget<ShinePrimaryButton>(
      find.widgetWithText(ShinePrimaryButton, 'No farm fits'),
    );
    expect(button.onPressed, isNull);

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Show 5 farms'), findsOneWidget);
    await tester.tap(find.text('Within 10 km'));
    await tester.tap(find.text('Cotton'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show 2 farms'));
    await tester.pumpAndSettle();
    expect(chosen!.narrow.withinKm, 10);
    expect(chosen!.narrow.crops, {'cotton'});
    expect(chosen!.narrow.count, 2);
  });

  testWidgets('with location off it says so and offers to turn it on',
      (tester) async {
    final place = _Place(
      const LocationState(problem: LocationProblem.notAllowed),
    );
    await open(tester, place: place);
    expect(find.text('Within 5 km'), findsNothing);
    final before = place.asked;
    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    expect(place.asked, before + 1);
    // The rest of the sheet still works.
    await tester.tap(find.text('Over 25'));
    await tester.pumpAndSettle();
    expect(find.text('Show 1 farm'), findsOneWidget);
  });

  for (final locale in ['en', 'te', 'kn']) {
    testWidgets('fits a narrow phone with large words, $locale',
        (tester) async {
      await open(
        tester,
        place: _Place(
          const LocationState(problem: LocationProblem.off),
        ),
        now: (
          narrow: const FarmNarrow(size: FarmSize.over25),
          order: SortOrder.nameAsc,
        ),
        locale: locale,
        textScale: 1.3,
        width: 320,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
