import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/saved_page.dart';
import '../../../shared/widgets/money_row.dart';
import '../../../shared/widgets/photo_banner.dart';
import '../../../shared/widgets/product_photo.dart';

/// What Shine Gold sells to its farmers, by kind, with the picture first.
class ShopScreen extends ConsumerWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final points = ref.watch(pointsProvider).data;
    return SavedPage<List<Product>>(
      isTab: true,
      title: l10n.navShop,
      main: productsProvider,
      also: [pointsProvider, farmerAccountProvider],
      skeleton: const _Skeleton(),
      empty: (_, products) => products.isEmpty
          ? ShineEmptyState(
              icon: Icons.storefront_rounded,
              title: l10n.noProducts,
              subtitle: l10n.noProductsHelp,
            )
          : null,
      children: (context, products) => [
        const SizedBox(height: AppSpacing.sm),
        PhotoBanner(
          photo: ShinePhoto.sowing,
          title: l10n.shopHelp,
          wordsAtEnd: true,
        ),
        if (points != null && points.balance > 0) ...[
          const SizedBox(height: AppSpacing.md),
          RowGroup(
            children: [
              MoneyRow(
                color: AppColors.chart2,
                icon: Icons.stars_rounded,
                title: l10n.pointsCount(points.balance),
                line: l10n.pointsOffNextOrder(rupees(points.value)),
                onTap: () => unawaited(context.push(AppRoutes.farmerPoints)),
              ),
            ],
          ),
        ],
        for (final (category, title) in [
          (ProductCategory.fertilizer, l10n.fertilizers),
          (ProductCategory.bioPesticide, l10n.bioPesticides),
          (ProductCategory.other, l10n.otherProducts),
        ])
          if (products.any((p) => p.category == category)) ...[
            SectionHeader(title: title),
            _Shelf([
              for (final product in products)
                if (product.category == category) product,
            ]),
          ],
      ],
    );
  }
}

/// Two or three products side by side; one on a line when text is large or when
/// it is the last one left.
class _Shelf extends StatelessWidget {
  const _Shelf(this.products);

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final across = isCramped(context)
        ? 1
        : MediaQuery.sizeOf(context).width >= 600
            ? 3
            : 2;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        spacing: AppSpacing.md,
        children: [
          for (var i = 0; i < products.length; i += across)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.md,
                children: [
                  for (final product in products.skip(i).take(across))
                    Expanded(
                      child: _ProductCard(
                        product,
                        wide: across == 1 || i == products.length - 1,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard(this.product, {required this.wide});

  final Product product;

  /// Picture beside the words instead of above them.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(product.name, style: text.titleMedium),
        Text(product.pack, style: text.bodyMedium),
        const SizedBox(height: AppSpacing.xs),
        if (product.available)
          Text(
            rupees(product.price),
            style: text.titleLarge?.copyWith(color: AppColors.leaf),
          )
        else
          ShineTag(label: l10n.notAvailableNow, icon: Icons.block_rounded),
      ],
    );
    return ShineCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => unawaited(context.push(AppRoutes.farmerProduct(product.id))),
      child: wide
          ? Row(
              spacing: AppSpacing.md,
              children: [
                SizedBox.square(
                  dimension: 88,
                  child: ProductPhoto(product: product),
                ),
                Expanded(child: words),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                SizedBox(height: 112, child: ProductPhoto(product: product)),
                words,
              ],
            ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    if (isCramped(context)) return const RowsSkeleton();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xxl,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        spacing: AppSpacing.md,
        children: [
          for (var row = 0; row < 2; row++)
            Row(
              spacing: AppSpacing.md,
              children: [
                for (var i = 0; i < 2; i++)
                  const Expanded(
                    child: SkeletonBone(
                      height: 228,
                      radius: AppSpacing.radiusLg,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
