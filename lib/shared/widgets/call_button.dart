import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../utils/contact_launcher.dart';
import '../utils/l10n_ext.dart';

/// Rings somebody from their row in a list.
class CallButton extends StatelessWidget {
  const CallButton({super.key, required this.name, required this.phone});

  final String name;
  final String phone;

  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
        style: IconButton.styleFrom(
          backgroundColor: AppColors.leafSoft,
          foregroundColor: AppColors.leaf,
          minimumSize: const Size.square(48),
        ),
        tooltip: context.l10n.callPerson(name),
        icon: const Icon(Icons.call_rounded, size: 22),
        onPressed: () => unawaited(ContactLauncher.callOrSnack(context, phone)),
      );
}
