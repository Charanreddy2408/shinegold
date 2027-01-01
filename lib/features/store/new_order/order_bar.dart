import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../data/models/store.dart';
import '../../../shared/motion/rolling_number.dart';
import '../../../shared/motion/springy.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/product_photo.dart';

/// The order so far, over the button: each product hops into the row as it is
/// added, and the total rolls on. Away while nothing is chosen.
class OrderBar extends StatelessWidget {
  const OrderBar({super.key, required this.draft});

  final OrderDraft draft;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AnimatedSize(
      duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.quick,
      curve: AppMotion.easeOut,
      alignment: Alignment.topCenter,
      child: draft.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                spacing: AppSpacing.lg,
                children: [
                  ExcludeSemantics(
                    child: _Products(draft.counts.keys.toList()),
                  ),
                  Expanded(
                    child: Text(
                      context.l10n.packsInOrder(draft.packs),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium,
                    ),
                  ),
                  RollingNumber(rupees(draft.total), style: text.titleLarge),
                ],
              ),
            ),
    );
  }
}

/// Small pictures lying over each other, the last one on top.
class _Products extends StatelessWidget {
  const _Products(this.products);

  final List<Product> products;

  static const _size = 44.0, _step = 22.0, _most = 4;

  @override
  Widget build(BuildContext context) {
    final shown = products.length > _most
        ? products.sublist(products.length - _most)
        : products;
    return Springy(
      to: _size + _step * (shown.length - 1),
      spring: AppSprings.panel,
      builder: (_, width, child) =>
          SizedBox(width: width, height: _size, child: child),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (i, product) in shown.indexed)
            Springy(
              key: ValueKey(product.id),
              to: _step * i,
              spring: AppSprings.layout,
              builder: (_, left, child) => Transform.translate(
                offset: Offset(left, 0),
                child: child,
              ),
              child: Springy(
                to: 1,
                from: 0.5,
                spring: AppSprings.swap,
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: SizedBox.square(
                      dimension: _size - 4,
                      child: ClipOval(child: ProductPhoto(product: product)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
