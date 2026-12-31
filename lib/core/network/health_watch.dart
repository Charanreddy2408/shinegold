import 'dart:async';

import 'package:dio/dio.dart';

import 'trouble.dart';

/// Listens to every request to our own server and says how the line is doing.
/// It changes nothing about them.
class HealthWatch extends Interceptor {
  HealthWatch({this.patience = const Duration(seconds: 6)});

  /// A server that slept needs up to a minute for its first answer. After this
  /// long the person is told, instead of looking at a page that does nothing.
  final Duration patience;

  void Function(Duration took)? onAnswer;
  void Function(Object error, Trouble trouble, String where)? onFailure;
  void Function()? onSlow;

  final _waiting = <RequestOptions, (Stopwatch, Timer)>{};

  bool _ours(RequestOptions request) => request.extra['_skipAuth'] != true;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // A photo may take its time.
    if (_ours(options) && options.data is! FormData && onSlow != null) {
      _waiting[options] = (
        Stopwatch()..start(),
        Timer(patience, () => onSlow?.call()),
      );
    }
    handler.next(options);
  }

  Duration? _done(RequestOptions options) {
    final (watch, timer) = _waiting.remove(options) ?? (null, null);
    timer?.cancel();
    return watch?.elapsed;
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler next) {
    final took = _done(response.requestOptions);
    if (took != null) onAnswer?.call(took);
    next.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final request = err.requestOptions;
    final took = _done(request);
    if (_ours(request) && err.type != DioExceptionType.cancel) {
      final trouble = Trouble.of(err);
      // Any answer at all means the line works.
      if (err.response != null && took != null) onAnswer?.call(took);
      onFailure?.call(
          err, trouble, '${request.method} ${_shape(request.path)}');
    }
    handler.next(err);
  }

  /// The address without whose it is: `/farms/8f3c…` becomes `/farms/:id`.
  static String _shape(String path) => path
      .split('?')
      .first
      .split('/')
      .map(
          (part) => part.contains(RegExp(r'\d')) && part != 'v1' ? ':id' : part)
      .join('/');
}
