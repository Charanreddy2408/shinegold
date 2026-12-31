import 'package:flutter/widgets.dart';

/// Remembers half-written text when a sheet is closed by mistake.
///
/// Kept in memory only and cleared on sign-out.
abstract final class Drafts {
  static final _text = <String, String>{};

  /// A text field that starts with the draft saved under [key], if any.
  static TextEditingController controller(String key, {String initial = ''}) {
    final controller =
        TextEditingController(text: _text[key] ?? initial);
    controller.addListener(() {
      if (controller.text == initial) {
        _text.remove(key);
      } else {
        _text[key] = controller.text;
      }
    });
    return controller;
  }

  /// Call once the text has been saved for real.
  static void discard(String key) => _text.remove(key);

  static void clear() => _text.clear();
}
