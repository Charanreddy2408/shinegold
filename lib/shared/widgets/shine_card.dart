import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import 'press_scale.dart';
import 'corners.dart';

/// White surface with one hairline and one soft shadow.
///
/// [accentColor] tints the edge when the card itself is in a state, such as
/// selected or overdue. Say the state in words inside the card as well.
class ShineCard extends StatelessWidget {
  const ShineCard({
    super.key,
    required this.child,
    this.onTap,
    this.accentColor,
    this.color = AppColors.surfaceCard,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? accentColor;
  final Color color;
  final EdgeInsets padding;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final shape = AppTheme.shape(
      AppSpacing.radiusLg,
      side: accentColor == null
          ? const BorderSide(color: AppColors.hairline)
          : BorderSide(color: accentColor!, width: 1.5),
    );
    final content = Corners(
      outer: AppSpacing.radiusLg,
      // Rows from edge to edge keep the usual distance themselves.
      gap: padding.left > 0 ? padding.left : AppSpacing.lg,
      child: Padding(padding: padding, child: child),
    );

    Widget surface(Widget inner) => DecoratedBox(
          decoration: ShapeDecoration(
            shape: AppTheme.shape(AppSpacing.radiusLg),
            shadows: AppColors.cardShadow,
          ),
          child: Material(
            color: color,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: inner,
          ),
        );

    if (onTap == null) return surface(content);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: PressScale(
        builder: (_, states) => surface(
          InkWell(statesController: states, onTap: onTap, child: content),
        ),
      ),
    );
  }
}
