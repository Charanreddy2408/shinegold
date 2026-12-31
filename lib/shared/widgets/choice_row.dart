import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import 'glide.dart';
import 'press_scale.dart';

/// One choice out of a few, side by side, scrolling sideways when they do not
/// fit. The first one lines up with the content below, and all are as tall as
/// the tallest whatever the script. The gold pill slides to the chosen one.
class ChoiceRow<T> extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      clipBehavior: Clip.none,
      child: Glide(
        count: values.length,
        index: values.indexOf(selected),
        builder: (context, keys) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              for (final (i, value) in values.indexed)
                KeyedSubtree(
                  key: keys[i],
                  child: _Choice(
                    label: label(value),
                    selected: value == selected,
                    filled: false,
                    onTap: () {
                      onSelected(value);
                      _reveal(keys[i]);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// A choice half off the edge comes all the way in once it is tapped.
  static void _reveal(GlobalKey key) {
    final item = key.currentContext;
    if (item == null) return;
    Scrollable.ensureVisible(
      item,
      alignment: 0.5,
      duration: AppMotion.reduced(item) ? Duration.zero : AppMotion.glide,
      curve: AppMotion.easeOut,
    );
  }
}

/// One answer out of a few, standing on its own: gold when it is the chosen
/// one.
class ShineChoice extends StatelessWidget {
  const ShineChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.sides = AppSpacing.lg,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Space left and right of the label.
  final double sides;

  @override
  Widget build(BuildContext context) => _Choice(
        label: label,
        selected: selected,
        filled: true,
        sides: sides,
        onTap: onTap,
      );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.filled,
    required this.onTap,
    this.sides = AppSpacing.lg,
  });

  final String label;
  final bool selected;

  /// Paints its own gold. Without it the pill sliding behind does.
  final bool filled;
  final VoidCallback onTap;
  final double sides;

  @override
  Widget build(BuildContext context) {
    final gold = selected && filled;
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 14,
          color: selected ? AppColors.ink : AppColors.textSecondary,
        );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: PressScale(
        builder: (_, states) => AnimatedContainer(
          duration:
              AppMotion.reduced(context) ? Duration.zero : AppMotion.quick,
          curve: AppMotion.easeOut,
          decoration: ShapeDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gold
                  ? AppColors.sunGradient.colors
                  : List.filled(
                      3,
                      AppColors.surfaceCard.withValues(alpha: filled ? 1 : 0),
                    ),
            ),
            shadows: gold ? AppColors.chosenShadow : const [],
            shape: AppTheme.shape(
              AppSpacing.radiusMd,
              side: BorderSide(
                color: selected
                    ? AppColors.sunRim.withValues(alpha: filled ? 1 : 0)
                    : AppColors.field.withValues(alpha: filled ? 1 : 0.55),
              ),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              statesController: states,
              customBorder: AppTheme.shape(AppSpacing.radiusMd),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: sides,
                    vertical: AppSpacing.sm,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: style,
                    ),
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
