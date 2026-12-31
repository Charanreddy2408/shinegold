import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/widgets/shine_image.dart';

/// The product as it looks in the hand. Until there is a photo, a quiet sign of
/// what kind of thing it is.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.product,
    this.radius = AppSpacing.radiusMd,
    this.iconSize = 48,
  });

  final Product product;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final sign = Center(
      child: Icon(
        switch (product.category) {
          ProductCategory.fertilizer => Icons.grass_rounded,
          ProductCategory.bioPesticide => Icons.pest_control_rounded,
          ProductCategory.other => Icons.inventory_2_rounded,
        },
        size: iconSize,
        color: AppColors.leaf,
      ),
    );
    final url = product.photoUrl;
    return url != null
        ? ShineImage(url: url, radius: radius, placeholder: sign)
        : ClipRSuperellipse(
            borderRadius: BorderRadius.circular(radius),
            child: ColoredBox(color: AppColors.leafSoft, child: sign),
          );
  }
}
