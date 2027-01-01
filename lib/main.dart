import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'shared/motion/steady_frames.dart';
import 'shared/services/app_start.dart';
import 'shared/services/problem_log.dart';
import 'shared/widgets/broken_part.dart';
import 'shared/widgets/scene_pictures.dart';

/// Nothing slow belongs here: until [runApp] the person looks at an empty
/// launch screen. Sound, notifications and the server start when first used.
Future<void> main() async {
  SteadyFrames();
  _catchEverything();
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
    yield LicenseEntryWithLineBreaks(
      const ['Akaya Kanadaka', 'Akaya Telivigala'],
      await rootBundle.loadString('assets/fonts/OFL-Akaya.txt'),
    );
  });
  await Future.wait([
    AppStart.load(),
    // So the first picture is the whole scene. A slow phone starts without.
    ScenePictures.instance
        .load()
        .timeout(const Duration(milliseconds: 700), onTimeout: () {}),
  ]);
  runApp(const ProviderScope(child: ShineGoldApp()));
}

/// Whatever breaks is written down for the status page, and takes only its own
/// corner of the screen with it.
void _catchEverything() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // A picture that did not load is not a broken app.
    if (!details.silent && details.library != 'image resource service') {
      ProblemLog.instance.crash(details.exception, details.stack);
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('$error\n$stack');
    ProblemLog.instance.crash(error, stack);
    return true;
  };
  if (!kDebugMode) ErrorWidget.builder = (_) => const BrokenPart();
}
