import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shine_gold/core/config/app_config.dart';
import 'package:shine_gold/core/network/api_exception.dart';
import 'package:shine_gold/core/network/dio_client.dart';
import 'package:shine_gold/core/network/trouble.dart';
import 'package:shine_gold/core/theme/app_theme.dart';
import 'package:shine_gold/data/models/app_remote_config.dart';
import 'package:shine_gold/features/status/health_frame.dart';
import 'package:shine_gold/features/status/status_screen.dart';
import 'package:shine_gold/l10n/app_localizations.dart';
import 'package:shine_gold/shared/providers/app_health.dart';
import 'package:shine_gold/shared/providers/app_remote_config_provider.dart';
import 'package:shine_gold/shared/services/problem_log.dart';

/// A server that says what the test tells it to; null is no answer at all.
class _Server extends Interceptor {
  int? status = 200;
  Object? body = <String, dynamic>{};

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final code = status;
    if (code == 200) {
      handler.resolve(
        Response(requestOptions: options, statusCode: 200, data: body),
        true,
      );
    } else {
      handler.reject(
        DioException(
          requestOptions: options,
          type: code == null
              ? DioExceptionType.connectionError
              : DioExceptionType.badResponse,
          response: code == null
              ? null
              : Response(requestOptions: options, statusCode: code, data: body),
        ),
        true,
      );
    }
  }
}

void main() {
  late _Server server;
  late ProviderContainer app;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProblemLog.instance.value = const [];
    server = _Server();
    final client = DioClient();
    client.dio.interceptors.add(server);
    app = ProviderContainer(
      overrides: [dioClientProvider.overrideWithValue(client)],
    );
  });

  Future<void> ask() async {
    try {
      await app
          .read(dioClientProvider)
          .dio
          .get<Object?>('/api/v1/farms/8f3c21/visits');
    } catch (_) {}
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> show(WidgetTester tester, [Widget? page]) async {
    app.listen(appHealthProvider, (_, __) {});
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: app,
        child: MaterialApp(
          theme: AppTheme.forLocale(const Locale('en')),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => HealthFrame(child: child!),
          home: page ?? const Scaffold(body: TextField()),
        ),
      ),
    );
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    app.dispose();
    await tester.pump(const Duration(minutes: 1));
  }

  test('the version in the app is the one it is published as', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((line) => line.startsWith('version:'));
    expect(line, startsWith('version: ${AppConfig.version}+'));
  });

  test('versions are compared as numbers, and nonsense locks nobody out', () {
    expect(isOlder('1.0.9', '1.0.18'), isTrue);
    expect(isOlder('1.0.18', '1.0.9'), isFalse);
    expect(isOlder('1.0.18', '1.0.18+20'), isFalse);
    expect(isOlder('1.0', '1.0.1'), isTrue);
    expect(isOlder('1.0.18', 'latest'), isFalse);
    expect(isOlder('1.0.18', null), isFalse);
  });

  test('each failure is told apart', () {
    ApiException e(int? status, [String? code]) =>
        ApiException('', statusCode: status, code: code);
    expect(Trouble.of(e(null)), Trouble.offline);
    expect(Trouble.of(e(500)), Trouble.server);
    expect(Trouble.of(e(503)), Trouble.server);
    expect(Trouble.of(e(503, 'maintenance')), Trouble.maintenance);
    expect(Trouble.of(e(426)), Trouble.outdated);
    expect(Trouble.of(e(501)), Trouble.notReady);
    expect(Trouble.of(e(403)), Trouble.notAllowed);
    expect(Trouble.of(e(404)), Trouble.gone);
  });

  testWidgets('no answer is said once, and the line goes when it is back',
      (tester) async {
    await show(tester);
    await tester.enterText(find.byType(TextField), 'half a sentence');
    server.status = null;
    unawaited(ask());
    for (var i = 0; i < 9; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('No signal right now'), findsOneWidget);

    server.status = 200;
    // Nobody presses anything: it looks by itself after a few seconds.
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Connected again'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Connected again'), findsNothing);
    expect(find.text('half a sentence'), findsOneWidget);
    await end(tester);
  });

  testWidgets('closed for work covers the page and keeps what was typed',
      (tester) async {
    await show(tester);
    await tester.enterText(find.byType(TextField), 'half a sentence');
    server
      ..status = 503
      ..body = {'code': 'maintenance', 'detail': 'Closed'};
    await tester.runAsync(ask);
    await tester.pump();
    expect(find.text('We are working on Shine Gold'), findsOneWidget);

    server
      ..status = 200
      ..body = <String, dynamic>{};
    await tester.tap(find.text('Check again'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('We are working on Shine Gold'), findsNothing);
    expect(find.text('half a sentence'), findsOneWidget);
    await end(tester);
  });

  testWidgets('an app that is too old says where the new one is',
      (tester) async {
    await show(tester);
    server.body = {
      'min_app_version': '99.0.0',
      'update_url': 'https://play.google.com/store/apps/details?id=x',
    };
    await tester
        .runAsync(() => app.read(appRemoteConfigProvider.notifier).load());
    await tester.pump();
    expect(find.text('Get the new app'), findsOneWidget);
    await end(tester);
  });

  testWidgets('the status page lists problems without saying whose',
      (tester) async {
    app.listen(appHealthProvider, (_, __) {});
    server.status = 500;
    await tester.runAsync(ask);
    expect(
        ProblemLog.instance.value.single.where, 'GET /api/v1/farms/:id/visits');
    server.status = 200;
    tester.view
      ..physicalSize = const Size(320, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, const StatusScreen());
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Everything is working'), findsOneWidget);
    expect(find.text('Shine Gold did not answer'), findsOneWidget);
    expect(find.text('Send to the office'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await end(tester);
  });
}
