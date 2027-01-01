import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real fonts for every test. The default test font draws each
/// letter as a square, which hides real wrapping in Telugu and Kannada.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (family, file) in const [
    ('Anek', 'AnekLatin'),
    ('AnekTelugu', 'AnekTelugu'),
    ('AnekKannada', 'AnekKannada'),
  ]) {
    final loader = FontLoader(family);
    for (final weight in const ['Medium', 'SemiBold', 'Bold']) {
      loader.addFont(
        File('assets/fonts/$file-$weight.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    }
    await loader.load();
  }
  // The hand-drawn greeting.
  for (final (family, file) in const [
    ('Akaya', 'AkayaKanadaka'),
    ('AkayaTelugu', 'AkayaTelivigala'),
  ]) {
    await (FontLoader(family)
          ..addFont(
            File('assets/fonts/$file-Regular.ttf')
                .readAsBytes()
                .then(ByteData.sublistView),
          ))
        .load();
  }
  await testMain();
}
