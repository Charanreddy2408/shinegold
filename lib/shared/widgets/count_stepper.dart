import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../motion/rolling_number.dart';
import '../utils/l10n_ext.dart';
import 'corners.dart';

/// A count between a minus and a plus.
class CountStepper extends StatelessWidget {
  const CountStepper({
    super.key,
    required this.count,
    required this.onLess,
    required this.onMore,
    this.size = 52,
  });

  final int count;
  final VoidCallback? onLess;
  final VoidCallback? onMore;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget step(IconData icon, String tip, VoidCallback? onPressed) =>
        IconButton.outlined(
          tooltip: tip,
          onPressed: onPressed,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            fixedSize: Size.square(size),
            foregroundColor: AppColors.leaf,
            side: const BorderSide(color: AppColors.field),
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(
                  Corners.of(context, AppSpacing.radiusMd)),
            ),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        step(Icons.remove_rounded, l10n.oneLess, onLess),
        SizedBox(
          width: size + 4,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: RollingNumber(
              '$count',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        ),
        step(Icons.add_rounded, l10n.oneMore, onMore),
      ],
    );
  }
}
