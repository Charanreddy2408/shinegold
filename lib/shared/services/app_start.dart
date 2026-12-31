import 'package:shared_preferences/shared_preferences.dart';

/// The small things the first picture needs: the language, and who is signed
/// in. Read once before the app is drawn, so the first screen is already the
/// right one. Everything slower waits until something needs it.
class AppStart {
  AppStart._();

  static SharedPreferences? _saved;

  /// Null in a test, or when the phone could not read its settings. Everything
  /// that uses it then reads them again later.
  static SharedPreferences? get saved => _saved;

  static Future<void> load() async {
    try {
      _saved = await SharedPreferences.getInstance();
    } catch (_) {
      _saved = null;
    }
  }
}
