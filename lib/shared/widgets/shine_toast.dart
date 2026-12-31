import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';

/// How long an Undo stays on offer.
const undoWindow = Duration(seconds: 5);

/// One short message at the bottom. A new one replaces the old at once, so
/// messages never queue up behind what the person is doing.
///
/// Pass [onUndo] when the action has already happened and can be reversed, or
/// [action] for another way forward, such as opening Settings. [onGone] runs
/// when the offer has passed unused.
void showShineToast(
  BuildContext context,
  String message, {
  VoidCallback? onUndo,
  bool isError = false,
  (String, VoidCallback)? action,
  VoidCallback? onGone,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final button = onUndo == null ? action : (context.l10n.undoLabel, onUndo);
  messenger.removeCurrentSnackBar();
  final shown = messenger.showSnackBar(
    SnackBar(
      duration:
          button != null || isError ? undoWindow : const Duration(seconds: 3),
      // With a screen reader on, Undo waits until it is dismissed.
      persist: button != null && MediaQuery.accessibleNavigationOf(context),
      content: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            size: 24,
            color: isError ? AppColors.error : AppColors.leaf,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(message)),
        ],
      ),
      action: button == null
          ? null
          : SnackBarAction(label: button.$1, onPressed: button.$2),
    ),
  );
  if (onGone != null) {
    unawaited(
      shown.closed.then((reason) {
        if (reason != SnackBarClosedReason.action) onGone();
      }),
    );
  }
}
