import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/farmer_app.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/store_data.dart';
import '../../shared/utils/cramped.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/bottom_action.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/product_photo.dart';
import '../../shared/widgets/saved_page.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/status_chip.dart';

String categoryName(AppLocalizations l10n, ProductCategory category) =>
    switch (category) {
      ProductCategory.fertilizer => l10n.fertilizers,
      ProductCategory.bioPesticide => l10n.bioPesticides,
      ProductCategory.other => l10n.otherProducts,
    };

ProductCategory _first(List<Product> products) => ProductCategory.values
    .firstWhere((c) => products.any((p) => p.category == c));

/// What farmers can buy. The office changes it; an executive reads the prices.
class ProductsScreen extends ConsumerWidget {
  const ProductsScreen({super.key});

  Future<void> _setAvailable(
    BuildContext context,
    WidgetRef ref,
    Product product,
    bool available,
  ) async {
    try {
      await ref.read(storeProvider).setAvailable(product, available);
    } catch (e) {
      if (!context.mounted) return;
      showShineToast(
        context,
        context.l10n.notSavedBecause(formatApiError(e)),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isAdmin = ref.watch(userRoleProvider) == UserRole.superAdmin;
    return SavedPage<List<Product>>(
      title: l10n.productsAndPrices,
      main: staffProductsProvider,
      notYet: l10n.storeNotOn,
      empty: (_, products) => products.isEmpty
          ? ShineEmptyState(
              icon: Icons.storefront_rounded,
              title: l10n.noProducts,
              subtitle: isAdmin ? null : l10n.officeAddsProducts,
            )
          : null,
      bottom: (_, __) => isAdmin
          ? BottomAction(
              child: ShinePrimaryButton(
                label: l10n.addProduct,
                icon: Icons.add_rounded,
                onPressed: () =>
                    unawaited(context.push(AppRoutes.storeProduct())),
              ),
            )
          : null,
      children: (context, products) => [
        for (final category in ProductCategory.values)
          if (products.any((p) => p.category == category)) ...[
            SectionHeader(
              title: categoryName(l10n, category),
              atTop: category == _first(products),
            ),
            RowGroup(
              indent: isCramped(context) ? 56 : 88,
              children: [
                for (final product in products)
                  if (product.category == category)
                    _ProductRow(
                      key: ValueKey(product.id),
                      product: product,
                      onAvailable: isAdmin
                          ? (available) => unawaited(
                                _setAvailable(context, ref, product, available),
                              )
                          : null,
                    ),
              ],
            ),
          ],
      ],
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({super.key, required this.product, this.onAvailable});

  final Product product;

  /// Null for somebody who only reads.
  final ValueChanged<bool>? onAvailable;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final cramped = isCramped(context);
    return InkWell(
      onTap: onAvailable == null
          ? null
          : () => unawaited(
                context.push(AppRoutes.storeProduct(id: product.id)),
              ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: cramped ? AppSpacing.sm : AppSpacing.lg,
          vertical: product.available ? AppSpacing.sm : AppSpacing.lg,
        ),
        child: Row(
          spacing: cramped ? AppSpacing.sm : AppSpacing.lg,
          children: [
            AnimatedOpacity(
              opacity: product.available ? 1 : 0.4,
              duration: AppMotion.quick,
              child: SizedBox.square(
                dimension: cramped ? 40 : 56,
                child: ExcludeSemantics(child: ProductPhoto(product: product)),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, style: text.titleMedium),
                  Text(
                    '${product.pack} · ${rupees(product.price)}',
                    style: text.bodyMedium,
                  ),
                  if (!product.available)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: ShineTag(
                        label: l10n.notAvailableNow,
                        icon: Icons.block_rounded,
                      ),
                    ),
                ],
              ),
            ),
            if (onAvailable != null)
              Semantics(
                label: '${l10n.inStock}: ${product.name}',
                child: Switch(
                  value: product.available,
                  onChanged: onAvailable,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
