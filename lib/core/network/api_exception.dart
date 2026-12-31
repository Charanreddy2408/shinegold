import 'package:dio/dio.dart';

import '../l10n/app_text.dart';
import 'json_helpers.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;

  /// The server's own short name for the reason, such as `maintenance`.
  final String? code;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;

  @override
  String toString() => message;
}

/// True when the failure is connectivity-level (no HTTP response), meaning
/// the request can be retried once the device is back online.
bool isNetworkError(Object error) {
  if (error is DioException) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return true;
    }
    // DioClient wraps failures; no status code means no server response.
    final nested = error.error;
    if (nested is ApiException) return nested.statusCode == null;
    return error.response == null;
  }
  if (error is ApiException) return error.statusCode == null;
  return false;
}

/// The HTTP status behind a failure, or null when the server never answered.
int? errorStatus(Object error) => switch (error) {
      final ApiException e => e.statusCode,
      final DioException e => e.response?.statusCode ??
          (e.error is ApiException
              ? (e.error! as ApiException).statusCode
              : null),
      _ => null,
    };

/// Whether the server says it is closed for work.
bool isMaintenance(Object error) => switch (error) {
      final ApiException e => e.code == 'maintenance',
      final DioException e => _code(e.response?.data) == 'maintenance' ||
          (e.error is ApiException && isMaintenance(e.error!)),
      _ => false,
    };

String? _code(Object? body) =>
    body is Map && body['code'] is String ? body['code'] as String : null;

/// What to tell the person: what happened and what to do about it. A 401 means
/// signing in again.
String formatApiError(Object error) => errorStatus(error) == 401
    ? AppText.now.errorSignInAgain
    : userFacingErrorMessage(error);

/// The same while signing in, where a 401 means a wrong ID or password and the
/// server says which.
String userFacingErrorMessage(Object error) {
  final failure = error is DioException && error.error is ApiException
      ? error.error! as ApiException
      : error;
  return switch (failure) {
    final ApiException e => e.message,
    final DioException e => apiExceptionFromDio(e).message,
    _ => _plain(failure),
  };
}

/// The words of an exception the app threw itself. Anything else is for
/// programmers.
String _plain(Object error) {
  final text = error.toString();
  return text.startsWith('Exception: ')
      ? text.substring('Exception: '.length)
      : AppText.now.errorUnknown;
}

String _messageForStatus(int? status) {
  final text = AppText.now;
  return switch (status) {
    null => text.errorOffline,
    400 || 422 => text.errorCheckDetails,
    401 => text.errorSignInAgain,
    403 => text.errorNotAllowed,
    404 => text.errorGone,
    409 => text.errorChangedMeanwhile,
    >= 500 => text.errorServer,
    _ => text.errorUnknown,
  };
}

/// Build [ApiException] from a failed request.
ApiException apiExceptionFromDio(DioException error) {
  final status = error.response?.statusCode;
  final said = apiErrorMessage(error.response?.data)?.trim() ?? '';
  // A server that broke has nothing useful to say.
  final useful = said.isNotEmpty && (status ?? 0) < 500;
  return ApiException(
    useful ? said : _messageForStatus(status),
    statusCode: status,
    code: _code(error.response?.data),
  );
}
