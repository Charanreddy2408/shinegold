import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  /// The same as in `pubspec.yaml`; a test holds them together.
  static const String version = '1.0.18';

  /// Production release builds must pass `--dart-define=PRODUCTION=true`
  /// together with [API_BASE_URL].
  static const bool isProduction = bool.fromEnvironment(
    'PRODUCTION',
    defaultValue: false,
  );

  /// Every page with sample data and no server, to look at the whole app:
  /// `--dart-define=SAMPLE_DATA=true`. Never in a production build.
  static const bool useMockData =
      bool.fromEnvironment('SAMPLE_DATA') && !isProduction;

  /// Override at build time:
  /// `--dart-define=API_BASE_URL=https://your-api.onrender.com`
  ///
  /// Local dev port **8000** — matches `fastapi dev` / `fastapi run` default
  /// and backend `pyproject.toml` `[tool.fastapi].port`.
  ///
  /// Defaults (non-production only):
  /// - Web / desktop / iOS simulator: `http://127.0.0.1:8000`
  /// - Android emulator: `http://10.0.2.2:8000` (host machine loopback)
  /// - Physical Android device: pass LAN IP via [API_BASE_URL]
  static const int apiPort = 8000;

  static const String _apiBaseUrlOverride = String.fromEnvironment(
    'API_BASE_URL',
  );

  static const String _defaultLocalHost = 'http://127.0.0.1:8000';
  static const String _androidEmulatorHost = 'http://10.0.2.2:8000';

  static String get baseUrl {
    if (_apiBaseUrlOverride.isNotEmpty) {
      return _normalizeBaseUrl(_apiBaseUrlOverride);
    }
    if (isProduction) {
      throw StateError(
        'Production build requires API_BASE_URL. '
        'See shinegold/dart_defines/production.json.example',
      );
    }
    if (!kIsWeb && Platform.isAndroid) return _androidEmulatorHost;
    return _defaultLocalHost;
  }

  static String _normalizeBaseUrl(String url) {
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  static const Duration mockNetworkDelay = Duration.zero;

  /// Pre-fills login when no saved employee ID exists (debug / local dev only).
  /// Empty in production builds. Override: `--dart-define=DEFAULT_EMPLOYEE_ID=...`
  static const String defaultEmployeeId = String.fromEnvironment(
    'DEFAULT_EMPLOYEE_ID',
    defaultValue: '',
  );

  /// Whether to show demo credentials on the login screen.
  static bool get showDemoCredentials => !isProduction && !kReleaseMode;
}
