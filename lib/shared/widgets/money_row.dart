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
    this.tag,
    this.onTap,
  });

  final IconData icon;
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
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                // Two lines stand in the middle of the row. A third needs
                // air of its own.
                vertical: tag == null ? AppSpacing.sm : AppSpacing.lg,
              ),
              child: Row(
                // The icon stands beside the two lines, not beside the tag.
                crossAxisAlignment: tag == null
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  TintIcon(icon: icon, size: 48),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          spacing: AppSpacing.sm,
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
                            if (onTap != null)
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                              ),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
