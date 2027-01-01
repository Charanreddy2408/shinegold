import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/product_photo.dart';
import '../../../shared/widgets/status_chip.dart';
import 'add_stepper.dart';

/// A product to add to an order, as often as the farmer needs it.
class ProductLine extends StatelessWidget {
  const ProductLine({
    super.key,
    required this.product,
    required this.count,
    required this.onChanged,
  });

  final Product product;
  final int count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final price = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(product.pack, style: text.bodyMedium),
        Text(rupees(product.price), style: text.titleSmall),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        spacing: AppSpacing.lg,
        children: [
          SizedBox.square(
            dimension: 72,
            child: ExcludeSemantics(child: ProductPhoto(product: product)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Above the count, so nothing moves when that opens.
                Text(product.name, style: text.titleMedium),
                if (product.available)
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: AppSpacing.xs,
                    children: [
                      price,
                      AddStepper(count: count, onChanged: onChanged),
                    ],
                  )
                else ...[
                  price,
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ShineTag(
                      label: l10n.notAvailableNow,
                      icon: Icons.block_rounded,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
