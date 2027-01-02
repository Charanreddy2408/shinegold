import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../motion/skeleton_reveal.dart';
import '../utils/l10n_ext.dart';
import 'balanced_text.dart';

/// The one bottom sheet. It follows the finger, dims with the drag, closes on
/// distance or a flick, and can be caught and turned around while it moves.
///
/// [footer] stays above the keyboard while the content scrolls. With [fills]
/// the sheet keeps full height and the content does its own scrolling.
Future<T?> showShineSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  required WidgetBuilder builder,
  WidgetBuilder? footer,
  bool fills = false,
}) =>
    showShineSheetBody<T>(
      context: context,
      builder: (context) => ShineSheetBody(
        title: title,
        subtitle: subtitle,
        footer: footer?.call(context),
        fills: fills,
        child: builder(context),
      ),
    );

/// The same sheet for content that changes itself, such as a form.
/// [builder] returns a widget that builds a [ShineSheetBody].
Future<T?> showShineSheetBody<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  final still = AppMotion.reduced(context);
  // A message from the page behind would sit half hidden under the sheet.
  ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 640),
    sheetAnimationStyle: AnimationStyle(
      duration: still ? Duration.zero : AppMotion.sheet,
      reverseDuration: still ? Duration.zero : AppMotion.quick,
      curve: AppMotion.drawer,
      reverseCurve: AppMotion.drawer.flipped,
    ),
    builder: builder,
  );
}

/// Layout inside a sheet: title, scrolling content, fixed footer.
class ShineSheetBody extends StatelessWidget {
  const ShineSheetBody({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.footer,
    this.fills = false,
    required this.child,
  });

  /// Before the title, such as the photo of the person it is about.
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? footer;
  final bool fills;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final content = SkeletonReveal(
      ground: AppColors.surfaceCard,
      child: child,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: fills ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                left: AppSpacing.lg,
                right: AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (leading != null)
                    Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.lg),
                      child: leading,
                    ),
                  Expanded(
                    child: Padding(
                      // Level with the cross.
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: BalancedText(title, style: text.titleLarge),
                          ),
                          if (subtitle != null)
                            Text(subtitle!, style: text.bodyMedium),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    tooltip: context.l10n.close,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            if (fills)
              Expanded(child: content)
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: content,
                ),
              ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}
