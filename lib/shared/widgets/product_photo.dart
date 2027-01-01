import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../data/models/farmer_app.dart';
import 'shine_image.dart';
import 'product_art.dart';
import 'corners.dart';

/// The product as it looks in the hand. Until there is a photo, the pack it
/// comes in is drawn.
class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.product,
    this.radius,
  });

  final Product product;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final art = ProductArt(product);
    final url = product.photoUrl;
    return url != null
        ? ShineImage(url: url, radius: radius, placeholder: art)
        : ClipRSuperellipse(
            borderRadius: BorderRadius.circular(
              radius ?? Corners.of(context, AppSpacing.radiusMd),
            ),
            child: art,
          );
  }
}
