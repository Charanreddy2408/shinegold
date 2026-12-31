import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/status_chip.dart';
import '../widgets/farmer_page.dart';
import 'product_photo.dart';

/// One product, and an order for it already typed into WhatsApp.
class ProductScreen extends ConsumerStatefulWidget {
  const ProductScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends ConsumerState<ProductScreen> {
  static const _most = 99;

  int _count = 1;

  Product? _find(List<Product> products) =>
      products.where((p) => p.id == widget.id).firstOrNull;

  Future<void> _order(Product product, String mobile) {
    final user = ref.read(currentUserProvider);
    return ContactLauncher.whatsappOrSnack(
      context,
      mobile,
      message: context.l10n.orderMessage(
        user?.name ?? '',
        user?.mobile ?? '',
        product.name,
        product.pack,
        _count,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final account = ref.watch(farmerAccountProvider).data;
    final mobile = account?.orderMobile;
    return FarmerPage<List<Product>>(
      title: l10n.navShop,
      main: productsProvider,
      also: [farmerAccountProvider],
      empty: (_, products) => _find(products) == null
          ? ShineEmptyState(
              icon: Icons.storefront_rounded,
              title: l10n.notHereAnyMore,
            )
          : null,
      bottom: (_, products) {
        final product = _find(products);
        if (product == null || !product.available || mobile == null) {
          return null;
        }
        return BottomAction(
          child: ShinePrimaryButton(
            icon: Icons.chat_rounded,
            label: l10n.orderOnWhatsApp,
            onPressed: () => _order(product, mobile),
          ),
        );
      },
      children: (context, products) {
        final product = _find(products)!;
        return [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 220,
                  child: ProductPhoto(
                    product: product,
                    radius: AppSpacing.radiusLg,
                    iconSize: 88,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Semantics(
                  header: true,
                  child: Text(product.name, style: text.headlineMedium),
                ),
                Text(product.pack, style: text.bodyLarge),
                Text(
                  rupees(product.price),
                  style: text.displaySmall?.copyWith(color: AppColors.leaf),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (!product.available)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ShineTag(
                      label: l10n.notAvailableNow,
                      icon: Icons.block_rounded,
                    ),
                  )
                else ...[
                  _HowMany(
                    count: _count,
                    total: rupees(product.price * _count),
                    onLess: _count > 1 ? () => setState(() => _count--) : null,
                    onMore:
                        _count < _most ? () => setState(() => _count++) : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    mobile == null && account != null
                        ? l10n.noNumberToOrder
                        : l10n.orderOnWhatsAppHelp,
                    style: text.bodyMedium,
                  ),
                ],
                for (final (title, words) in [
                  (l10n.aboutProduct, product.about),
                  (l10n.howToUse, product.howToUse),
                ])
                  if (words != null) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    Text(title, style: text.titleLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(words, style: text.bodyLarge),
                  ],
              ],
            ),
          ),
        ];
      },
    );
  }
}

/// A count with a minus and a plus, and what that many cost.
class _HowMany extends StatelessWidget {
  const _HowMany({
    required this.count,
    required this.total,
    required this.onLess,
    required this.onMore,
  });

  final int count;
  final String total;
  final VoidCallback? onLess;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    Widget step(IconData icon, String tip, VoidCallback? onPressed) =>
        IconButton.outlined(
          tooltip: tip,
          onPressed: onPressed,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            fixedSize: const Size.square(52),
            foregroundColor: AppColors.leaf,
            side: const BorderSide(color: AppColors.field),
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
          ),
        );
    return ShineCard(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.md,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.howMany, style: text.bodyLarge),
              Semantics(
                liveRegion: true,
                child: Text(total, style: text.titleLarge),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              step(Icons.remove_rounded, l10n.oneLess, onLess),
              SizedBox(
                width: 56,
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: text.headlineSmall,
                ),
              ),
              step(Icons.add_rounded, l10n.oneMore, onMore),
            ],
          ),
        ],
      ),
    );
  }
}
