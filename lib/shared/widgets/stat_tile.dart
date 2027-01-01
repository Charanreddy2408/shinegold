import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../utils/cramped.dart';
import 'press_scale.dart';
import 'corners.dart';
import 'status_chip.dart';

/// One reading: what it is, how much, and its own colour. Opens the list behind
/// the number when there is one.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.write,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final double value;
  final Color color;

  /// How the number is written. Whole when left out.
  final String Function(double value)? write;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shape = AppTheme.shape(AppSpacing.radiusLg);
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: PressScale(
          builder: (_, states) => Material(
            shape: shape,
            color: Color.lerp(AppColors.surfaceCard, color, 0.16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              statesController: states,
              onTap: onTap,
              child: Corners(
                outer: AppSpacing.radiusLg,
                gap: AppSpacing.lg,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            icon,
                            size: 24,
                            // Pale gold needs ink in it to be seen.
                            color: Color.lerp(color, AppColors.ink, 0.35),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            // Loose inside, or a wide box makes it taller.
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              heightFactor: 1,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: CountUp(
                                  value: value,
                                  write: write,
                                  style: text.headlineMedium,
                                ),
                              ),
                            ),
                          ),
                          if (onTap != null)
                            const Icon(
                              Icons.arrow_outward_rounded,
                              size: 16,
                              color: AppColors.textSecondary,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        label,
                        style: text.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The icon at the start of a row: quiet, and the same in every row, so what
/// people read is the words. A [tone] is for a row that is in a state.
class TintIcon extends StatelessWidget {
  const TintIcon({
    super.key,
    required this.icon,
    this.tone = ShineTone.done,
    this.size = 40,
  });

  final IconData icon;
  final ShineTone tone;
  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(
          shape: AppTheme.shape(Corners.of(context, size * 0.32)),
          color: tone.background,
        ),
        child: SizedBox.square(
          dimension: size,
          child: Icon(icon, size: 24, color: tone.foreground),
        ),
      );
}

/// A number that runs up to its value the first time, and from the old value to
/// the new one after that.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, this.write, this.style});

  final double value;
  final String Function(double value)? write;
  final TextStyle? style;

  String _text(double v) => write?.call(v) ?? '${v.round()}';

  @override
  Widget build(BuildContext context) => Semantics(
        label: _text(value),
        excludeSemantics: true,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value),
          duration:
              AppMotion.reduced(context) ? Duration.zero : AppMotion.reveal,
          curve: AppMotion.easeOut,
          builder: (_, v, __) => Text(_text(v), maxLines: 1, style: style),
        ),
      );
}

/// Tiles in rows of equal height: two across on a phone, more where they fit.
class StatGrid extends StatelessWidget {
  const StatGrid({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: LayoutBuilder(
          builder: (context, box) {
            final across = box.maxWidth > 620
                // Two readings share the width; they do not leave a gap.
                ? children.length.clamp(1, 3)
                : isCramped(context) && box.maxWidth < 300
                    ? 1
                    : 2;
            return Column(
              spacing: AppSpacing.sm,
              children: [
                for (var i = 0; i < children.length; i += across)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.sm,
                      children: [
                        for (var j = i; j < i + across; j++)
                          Expanded(
                            child: j < children.length
                                ? children[j]
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      );
}
