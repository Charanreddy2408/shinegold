import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import 'press_scale.dart';
import 'corners.dart';

/// A thing to do right now, such as calling: icon above its word, so it reads
/// at a glance and still fits when the word is long.
class QuickAction extends StatelessWidget {
  const QuickAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: PressScale(
        builder: (_, states) => Material(
          color: AppColors.leafSoft,
          shape: AppTheme.shape(Corners.of(context, AppSpacing.radiusMd)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            statesController: states,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: AppSpacing.xs,
                children: [
                  Icon(icon, color: AppColors.leaf),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(color: AppColors.leaf),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A smaller thing to do beside the main button of a page, as high as the
/// button and with only its icon. [label] is for a long press and a screen
/// reader, so only for what everybody knows by its picture.
class SquareAction extends StatelessWidget {
  const SquareAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressScale(
        builder: (_, states) => DecoratedBox(
          decoration: ShapeDecoration(
            shape: AppTheme.shape(Corners.of(context, AppSpacing.radiusMd)),
            shadows: AppColors.cardShadow,
          ),
          child: IconButton.outlined(
            statesController: states,
            style: IconButton.styleFrom(
              foregroundColor: AppColors.leaf,
              backgroundColor: AppColors.surfaceCard,
              fixedSize: const Size.square(AppSpacing.buttonHeight),
              side: const BorderSide(color: AppColors.hairline),
              shape: AppTheme.shape(Corners.of(context, AppSpacing.radiusMd)),
            ),
            tooltip: label,
            icon: Icon(icon, size: 24),
            onPressed: onTap,
          ),
        ),
      );
}
