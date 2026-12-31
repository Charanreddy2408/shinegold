import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/l10n/app_text.dart';
import 'package:shine_gold/core/network/api_exception.dart';

void main() {
  tearDown(() => AppText.use(const Locale('en')));

  final request = RequestOptions(path: '/farms');
  DioException answered(int status, [Object? data]) => DioException(
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: status,
          data: data,
        ),
      );
  DioException wrapped(DioException e) =>
      DioException(requestOptions: request, error: apiExceptionFromDio(e));

  test('no signal says so, in the chosen language', () {
    final offline = DioException(
      requestOptions: request,
      type: DioExceptionType.connectionError,
    );
    expect(formatApiError(wrapped(offline)), startsWith('No connection'));
    for (final locale in ['te', 'kn']) {
      AppText.use(Locale(locale));
      final said = formatApiError(wrapped(offline));
      expect(said, isNot(contains(RegExp('[A-Za-z]'))));
      expect(said, isNotEmpty);
    }
  });

  test('what the server says about the form is kept', () {
    expect(
      formatApiError(answered(400, {'message': 'Mobile already used'})),
      'Mobile already used',
    );
  });

  test('a broken server never shows its insides', () {
    expect(
      formatApiError(answered(500, {'detail': 'psycopg2.OperationalError'})),
      startsWith('Shine Gold is not answering'),
    );
    expect(formatApiError(TypeError()), 'That did not work. Try again.');
  });

  test('401 means sign in again, except while signing in', () {
    final refused = answered(401, {'message': 'Invalid employee ID'});
    expect(formatApiError(wrapped(refused)), 'Log in again to continue.');
    expect(userFacingErrorMessage(wrapped(refused)), 'Invalid employee ID');
  });
}
