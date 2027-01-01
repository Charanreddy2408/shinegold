import 'package:flutter/material.dart';

import '../../core/network/trouble.dart';
import '../utils/l10n_ext.dart';
import 'shine_buttons.dart';
import 'shine_empty_state.dart';
import 'weather_art.dart';

/// The app is ahead of the server: this part starts when the server is
/// updated.
class NotOnYet extends StatelessWidget {
  const NotOnYet({super.key, required this.title, required this.onRetry});

  final String title;
  final VoidCallback onRetry;

  /// A server from before this part does not know the address.
  static bool isWhy(Object? error) => const {Trouble.gone, Trouble.notReady}
      .contains(Trouble.of(error));

  @override
  Widget build(BuildContext context) => ShineEmptyState(
        icon: Icons.build_rounded,
        weather: Weather.digging,
        title: title,
        subtitle: context.l10n.notOnYetHelp,
        action: ShineSecondaryButton(
          label: context.l10n.refreshStatus,
          icon: Icons.refresh_rounded,
          onPressed: onRetry,
        ),
      );
}
