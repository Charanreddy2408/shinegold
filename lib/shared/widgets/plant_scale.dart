import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../utils/cramped.dart';
import 'glide.dart';
import 'plant_mark.dart';
import 'press_scale.dart';

/// Excellent, good, fair or poor: four plants on one line, from one in flower
/// to one that hangs its head. Quicker to read in the sun than four words in
/// four boxes, and the gold pill slides to the chosen one.
class PlantScale<T> extends StatelessWidget {
  const PlantScale({
    super.key,
    required this.values,
    required this.selected,
    required this.healthOf,
    required this.nameOf,
    required this.onSelected,
  });

  final List<T> values;
  final T? selected;
  final double Function(T value) healthOf;
  final String Function(T value) nameOf;
  final ValueChanged<T> onSelected;

  /// Whether every one of these answers has a plant.
  static bool fits(Iterable<String> answers) =>
      answers.length > 2 &&
      answers.length < 6 &&
      answers.every((it) => PlantMark.healthOf(it) != null);

  @override
  Widget build(BuildContext context) {
    final chosen = values.indexWhere((it) => it == selected);
    return LayoutBuilder(
      builder: (context, box) {
        final across = isCramped(context) ? 2 : values.length;
        final width = (box.maxWidth / across).floorToDouble();
        return DecoratedBox(
          decoration: ShapeDecoration(
            color: AppColors.surfaceSunken,
            shape: AppTheme.shape(AppSpacing.radiusMd),
          ),
          child: Glide(
            count: values.length,
            index: chosen,
            builder: (context, keys) => Wrap(
              children: [
                for (final (i, value) in values.indexed)
                  SizedBox(
                    key: keys[i],
                    width: width,
                    child: _Plant(
                      name: nameOf(value),
                      health: healthOf(value),
                      selected: i == chosen,
                      onTap: () => onSelected(value),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Plant extends StatelessWidget {
  const _Plant({
    required this.name,
    required this.health,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final double health;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: PressScale(
          builder: (_, states) => Material(
            type: MaterialType.transparency,
            child: InkWell(
              statesController: states,
              customBorder: AppTheme.shape(AppSpacing.radiusMd),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  children: [
                    AnimatedScale(
                      scale: selected && !AppMotion.reduced(context) ? 1.12 : 1,
                      alignment: Alignment.bottomCenter,
                      duration: AppMotion.quick,
                      curve: AppMotion.easeOut,
                      child: PlantMark(health),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              fontSize: 14,
                              color: selected
                                  ? AppColors.ink
                                  : AppColors.textSecondary,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
