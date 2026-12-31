import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/datasources/mock/mock_seed_data.dart';
import 'package:shine_gold/features/executive/farm_detail/harvest_date_sheet.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/utils/drafts.dart';
import 'package:shine_gold/shared/widgets/admin_ui.dart';

Future<void> _open(
  WidgetTester tester,
  void Function(BuildContext) onOpen, {
  String locale = 'en',
}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.forLocale(Locale(locale)),
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => onOpen(context),
            child: const Text('go'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('go'));
  await tester.pumpAndSettle();
}

void main() {
  final farm = MockSeedData.farms.firstWhere((f) => f.hasHarvestDate);

  tearDown(Drafts.clear);

  testWidgets('harvest sheet: same day is explained, reason survives a swipe',
      (tester) async {
    HarvestChange? result;
    Future<void> open(BuildContext c) async =>
        result = await showHarvestDateSheet(c, farm);

    await _open(tester, open);
    await tester.tap(find.text('Save harvest date'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget, reason: 'stays open');

    await tester.enterText(find.byType(TextField), 'Heavy rain');
    await tester.fling(
      find.text('Update harvest date'),
      const Offset(0, 400),
      1500,
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(result, isNull);

    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Heavy rain'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final locale in ['en', 'te', 'kn']) {
    testWidgets('form sheet keeps its error inside, $locale', (tester) async {
      final field = TextEditingController(text: '1');
      addTearDown(field.dispose);
      bool? saved;
      var tries = 0;
      await _open(
        tester,
        locale: locale,
        (c) async => saved = await showAdminFormSheet(
          context: c,
          title: 'Mobile number',
          subtitle: 'Shown to your team',
          submitLabel: 'Save',
          fields: [
            AdminFormField(
              controller: field,
              label: 'Mobile',
              icon: Icons.phone_rounded,
            ),
          ],
          onSubmit: () async {
            if (tries++ == 0) throw Exception('no signal');
          },
        ),
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(saved, isNull);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(saved, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
