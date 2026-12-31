import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';

/// A `RowGroup` for a list of any length: only the rows on screen are built.
class SliverRowGroup extends StatelessWidget {
  const SliverRowGroup({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.indent = 76,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Where the hairlines start, so they line up with the text.
  final double indent;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        sliver: DecoratedSliver(
          decoration: ShapeDecoration(
            color: AppColors.surfaceCard,
            shape: AppTheme.shape(
              AppSpacing.radiusLg,
              side: const BorderSide(color: AppColors.hairline),
            ),
            shadows: AppColors.cardShadow,
          ),
          sliver: SliverList.separated(
            itemCount: itemCount,
            separatorBuilder: (_, __) => Divider(height: 1, indent: indent),
            // The touch colour stays inside the rounded ends of the card.
            itemBuilder: (context, i) => Material(
              type: MaterialType.transparency,
              clipBehavior: Clip.antiAlias,
              shape: AppTheme.shape(
                i == 0 || i == itemCount - 1 ? AppSpacing.radiusLg : 0,
              ),
              child: itemBuilder(context, i),
            ),
          ),
        ),
      );
}
