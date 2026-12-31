import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'shared/services/app_start.dart';

/// Nothing slow belongs here: until [runApp] the person looks at an empty
/// launch screen. Sound, notifications and the server start when first used.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      const ['Anek'],
      await rootBundle.loadString('assets/fonts/OFL.txt'),
    );
  });
  await AppStart.load();
  runApp(const ProviderScope(child: ShineGoldApp()));
}
