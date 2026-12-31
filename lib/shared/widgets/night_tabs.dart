import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';

/// One choice out of a few on the night field: gold when chosen, or a thin
/// outline when it matters less than what is above it.
class NightTabs<T> extends StatelessWidget {
  const NightTabs({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.quiet = false,
    this.localeOf,
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;
  final bool quiet;

  /// The language a label is written in, when it is not the app's own.
  final Locale? Function(T value)? localeOf;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        spacing: AppSpacing.xs,
        children: [
          for (final value in values)
            Semantics(
              button: true,
              selected: value == selected,
              inMutuallyExclusiveGroup: true,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  customBorder: AppTheme.shape(AppSpacing.radiusMd),
                  onTap: () => onSelected(value),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Center(
                      child: DecoratedBox(
                        decoration: _look(value == selected),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            label(value),
                            locale: localeOf?.call(value),
                            style: text.labelLarge?.copyWith(
                              color: value != selected
                                  ? AppColors.onNightSoft
                                  : quiet
                                      ? AppColors.sun
                                      : AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Decoration _look(bool chosen) => ShapeDecoration(
        gradient: chosen && !quiet ? AppColors.sunGradient : null,
        color: chosen && !quiet
            ? null
            : AppColors.onNight.withValues(alpha: chosen ? 0.10 : 0),
        shape: AppTheme.shape(
          AppSpacing.radiusMd,
          side: chosen && quiet
              ? BorderSide(color: AppColors.sun.withValues(alpha: 0.6))
              : BorderSide.none,
        ),
      );
}
