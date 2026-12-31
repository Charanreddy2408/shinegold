import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/data/models/enums.dart';
import 'package:shine_gold/data/models/user.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/auth_provider.dart';
import 'package:shine_gold/shared/widgets/aadhar_number_text.dart';

void main() {
  Future<void> pumpAs(WidgetTester tester, UserRole role) =>
      tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProvider.overrideWithValue(
              User(id: '1', employeeId: 'T1', name: 'Test', role: role),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: AadharNumberText(number: '123456789346')),
          ),
        ),
      );

  testWidgets('admin can reveal and hide the number', (tester) async {
    await pumpAs(tester, UserRole.superAdmin);
    expect(find.text('XXXX XXXX 9346'), findsOneWidget);

    await tester.tap(find.byTooltip('Show Aadhar number'));
    await tester.pump();
    expect(find.text('1234 5678 9346'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide Aadhar number'));
    await tester.pump();
    expect(find.text('XXXX XXXX 9346'), findsOneWidget);
  });

  testWidgets('executive only sees the last 4 digits', (tester) async {
    await pumpAs(tester, UserRole.executive);
    expect(find.text('XXXX XXXX 9346'), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
  });
}
