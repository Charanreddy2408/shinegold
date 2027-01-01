import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/cramped.dart';
import 'stat_tile.dart';

/// One dated line of money, as in a passbook: what it was, and how much.
class MoneyRow extends StatelessWidget {
  const MoneyRow({
    super.key,
    required this.icon,
    required this.title,
    required this.line,
    this.amount,
    this.isIn = false,
    this.color = AppColors.chart1,
    this.tag,
    this.onTap,
  });

  final IconData icon;

  /// Each kind of row keeps its own colour everywhere.
  final Color color;
  final String title;
  final String line;
  final String? amount;

  /// Money or points that came to the farmer.
  final bool isIn;
  final Widget? tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stacked = isCramped(context);
    final figure = amount == null
        ? null
        : Text(
            amount!,
            style: text.titleMedium
                ?.copyWith(color: isIn ? AppColors.leaf : AppColors.ink),
          );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  TintIcon(icon: icon, color: color, size: 48),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          spacing: AppSpacing.md,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title, style: text.titleMedium),
                                  if (stacked && figure != null) figure,
                                  Text(line, style: text.bodyMedium),
                                ],
                              ),
                            ),
                            if (!stacked && figure != null) figure,
                          ],
                        ),
                        // Under both, so a long one stays on one line.
                        if (tag != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: tag,
                          ),
                      ],
                    ),
                  ),
                  if (onTap != null)
                    const Padding(
                      padding: EdgeInsets.only(left: AppSpacing.xs),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
