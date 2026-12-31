import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'shared/providers/locale_provider.dart';
import 'shared/services/notification_service.dart';
import 'shared/widgets/voice_note_player.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      const ['Anek'],
      await rootBundle.loadString('assets/fonts/OFL.txt'),
    );
  });
  try {
    await ensureVoiceAudioContext();
  } catch (_) {
    // Audio setup is best-effort; playback will retry later.
  }

  try {
    await NotificationService.instance.initialize();
  } catch (_) {
    // Notifications are best-effort; app should still open.
  }

  try {
    // Primes the cached flag the router's redirect reads synchronously.
    await LocaleNotifier.isLanguagePromptDone();
  } catch (_) {
    // Falls back to the async check inside the login flow.
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(
    const ProviderScope(
      child: ShineGoldApp(),
    ),
  );
}
