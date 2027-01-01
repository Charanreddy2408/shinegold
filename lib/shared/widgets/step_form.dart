import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import 'animated_loading.dart';
import 'bottom_action.dart';
import 'shine_buttons.dart';

/// How far along a form is: one bar for each step.
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Row(
            spacing: AppSpacing.xs,
            children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: i <= step
                          ? AppColors.leaf
                          : Colors.white.withValues(alpha: 0.75),
                      shape: const StadiumBorder(),
                    ),
                    child: const SizedBox(height: AppSpacing.sm),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// The one button that moves on.
class StepAction extends StatelessWidget {
  const StepAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.missing = 0,
    this.above,
  });

  final String label;
  final VoidCallback onPressed;
  final bool busy;

  /// Required answers still to give, once they have been asked for.
  final int missing;

  /// What the button is about, such as the total so far.
  final Widget? above;

  @override
  Widget build(BuildContext context) => BottomAction(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (above != null) above!,
            if (missing > 0)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    context.l10n.answersStillNeeded(missing),
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(color: AppColors.error),
                  ),
                ),
              ),
            ShinePrimaryButton(
              label: label,
              isLoading: busy,
              onPressed: onPressed,
            ),
            SlowOperationNotice(active: busy),
          ],
        ),
      );
}

/// Brings the answer built at [target] into view. Only its own page scrolls;
/// the pages around it stay put.
void scrollToAnswer(BuildContext target) {
  final answer = target.findRenderObject();
  if (answer == null) return;
  final position = Scrollable.of(target).position;
  // With room for the label on the edge of a field.
  final offset = RenderAbstractViewport.of(answer)
      .getOffsetToReveal(
        answer,
        0,
        rect: answer.paintBounds.inflate(AppSpacing.lg),
      )
      .offset
      .clamp(position.minScrollExtent, position.maxScrollExtent);
  if (AppMotion.reduced(target)) {
    position.jumpTo(offset);
  } else {
    unawaited(
      position.animateTo(
        offset,
        duration: AppMotion.quick,
        curve: AppMotion.easeOut,
      ),
    );
  }
}

/// Not a lazy list: a missed answer must exist to be scrolled to.
class StepPage extends StatelessWidget {
  const StepPage({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: AppSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
}
