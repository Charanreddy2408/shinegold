import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'glide.dart';

/// One choice out of a few on the sky, marked by the gold pill, or by a white
/// one when it matters less than what is above it.
class SkyTabs<T> extends StatelessWidget {
  const SkyTabs({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.quiet = false,
    this.localeOf,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
  });

  final List<T> values;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;
  final bool quiet;

  /// The language a label is written in, when it is not the app's own.
  final Locale? Function(T value)? localeOf;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      // The pill's light may fall outside the row.
      clipBehavior: Clip.none,
      child: Glide(
        count: values.length,
        index: values.indexOf(selected),
        look: quiet ? PillLook.white : PillLook.gold,
        builder: (context, keys) => Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            for (final (i, value) in values.indexed)
              Semantics(
                button: true,
                selected: value == selected,
                inMutuallyExclusiveGroup: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    customBorder: AppTheme.shape(AppSpacing.radiusMd),
                    onTap: () => onSelected(value),
                    child: SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(48),
                      child: Center(
                        child: Padding(
                          key: keys[i],
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            label(value),
                            locale: localeOf?.call(value),
                            // The same line in every script, so the pill keeps
                            // its height on the way.
                            strutStyle: const StrutStyle(
                              fontFamily: AppTypography.family,
                              leadingDistribution: TextLeadingDistribution.even,
                              fontSize: 14,
                              height: 24 / 14,
                              forceStrutHeight: true,
                            ),
                            style: text.labelLarge?.copyWith(
                              color: value == selected
                                  ? AppColors.ink
                                  : AppColors.onSkySoft,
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
      ),
    );
  }
}
