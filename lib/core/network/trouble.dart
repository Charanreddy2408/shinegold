import 'api_exception.dart';

/// Why something did not work, in the few ways that matter to a person: each
/// has its own picture and its own way out.
enum Trouble {
  offline,
  server,

  /// Closed for work on purpose.
  maintenance,

  /// This version of the app is too old for the server.
  outdated,
  notAllowed,

  /// The thing itself is gone.
  gone,

  /// The server does not have this part yet.
  notReady,
  other;

  static Trouble of(Object? error) {
    if (error == null) return other;
    return switch (errorStatus(error)) {
      null => isNetworkError(error) ? offline : other,
      426 => outdated,
      501 => notReady,
      503 when isMaintenance(error) => maintenance,
      >= 500 => server,
      401 || 403 => notAllowed,
      404 || 410 => gone,
      _ => other,
    };
  }
}
