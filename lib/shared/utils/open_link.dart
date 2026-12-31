import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/shine_toast.dart';
import 'l10n_ext.dart';
import 'media_url.dart';

/// Opens a file, a video or a payment page in the app the phone uses for it.
/// Says so when nothing opened, and returns whether something did.
Future<bool> openLink(BuildContext context, String url) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(resolveMediaUrl(url)),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {}
  if (!opened && context.mounted) {
    showShineToast(context, context.l10n.fileNotOpened, isError: true);
  }
  return opened;
}
