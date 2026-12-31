import 'dart:ui';

import '../../l10n/app_localizations.dart';

/// The app's words for places with no screen to ask: network errors and
/// messages the phone shows later. Follows the chosen language.
abstract final class AppText {
  static AppLocalizations _now = lookupAppLocalizations(const Locale('en'));

  static AppLocalizations get now => _now;

  static void use(Locale locale) {
    if (AppLocalizations.delegate.isSupported(locale)) {
      _now = lookupAppLocalizations(locale);
    }
  }
}
