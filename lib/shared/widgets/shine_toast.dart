import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';

/// How long an Undo stays on offer.
const undoWindow = Duration(seconds: 5);

/// One short message at the bottom. A new one replaces the old at once, so
/// messages never queue up behind what the person is doing.
///
/// Pass [onUndo] when the action has already happened and can be reversed.
void showShineToast(
  BuildContext context,
  String message, {
  VoidCallback? onUndo,
  bool isError = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final label = context.l10n.undoLabel;
  messenger
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: onUndo != null || isError
            ? undoWindow
            : const Duration(seconds: 3),
        // With a screen reader on, Undo waits until it is dismissed.
        persist: onUndo != null && MediaQuery.accessibleNavigationOf(context),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_rounded,
              size: 20,
              color: isError ? AppColors.sun : Colors.white,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(message)),
          ],
        ),
        action: onUndo == null
            ? null
            : SnackBarAction(label: label, onPressed: onUndo),
      ),
    );
}
