import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../shared/widgets/corners.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/motion/rolling_number.dart';
import '../../../shared/motion/springy.dart';
import '../../../shared/utils/l10n_ext.dart';

/// A plus that opens into minus, count and plus with the first one added, and
/// closes again with the last one taken out. The plus stays under the finger.
class AddStepper extends StatelessWidget {
  const AddStepper({super.key, required this.count, required this.onChanged});

  final int count;
  final ValueChanged<int> onChanged;

  static const _side = 48.0;
  static const _open = 140.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget step(IconData icon, String tip, int to) => SizedBox.square(
          dimension: _side,
          child: IconButton(
            tooltip: tip,
            onPressed: () => onChanged(to),
            icon: Icon(icon),
            color: AppColors.ink,
          ),
        );
    return Springy(
      to: count > 0 ? 1 : 0,
      spring: AppSprings.layout,
      builder: (context, open, _) {
        final t = open.clamp(0.0, 1.0);
        return SizedBox(
          width: lerpDouble(_side, _open, open)!.clamp(_side, _open + 12),
          height: _side,
          child: Material(
            color: Color.lerp(AppColors.leafSoft, AppColors.sunSoft, t),
            shape: AppTheme.shape(
              Corners.of(context, AppSpacing.radiusMd),
              side: BorderSide(
                color: Color.lerp(AppColors.field, AppColors.sunRim, t)!,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                if (count > 0) ...[
                  Positioned(
                    left: 0,
                    child: Opacity(
                      opacity: t,
                      child:
                          step(Icons.remove_rounded, l10n.oneLess, count - 1),
                    ),
                  ),
                  Positioned(
                    left: _side,
                    right: _side,
                    top: 0,
                    bottom: 0,
                    child: Opacity(
                      opacity: t,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: RollingNumber(
                          '$count',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                    ),
                  ),
                ],
                Positioned(
                  right: 0,
                  child: step(Icons.add_rounded, l10n.oneMore, count + 1),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
