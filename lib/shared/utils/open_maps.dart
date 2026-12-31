import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/shine_toast.dart';
import 'l10n_ext.dart';

/// Opens the way to a place in Google Maps, or any map app or browser that can
/// show it.
Future<void> openDirections(
  BuildContext context,
  double latitude,
  double longitude,
) async {
  final place =
      '${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}';
  final web = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': place,
  });
  // canLaunchUrl often says no on Android 11+ even when opening works, so each
  // one is simply tried.
  for (final (uri, mode) in [
    (web, LaunchMode.externalApplication),
    (Uri.parse('geo:$place?q=$place'), LaunchMode.externalApplication),
    (web, LaunchMode.platformDefault),
  ]) {
    try {
      if (await launchUrl(uri, mode: mode)) return;
    } catch (_) {
      // The next one may still open.
    }
  }
  if (context.mounted) {
    showShineToast(context, context.l10n.couldNotOpenGoogleMaps, isError: true);
  }
}
