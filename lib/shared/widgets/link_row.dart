import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'stat_tile.dart';

/// One way on to another page, on one line inside a `RowGroup`.
class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.line,
    this.color = AppColors.chart1,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: 72,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        leading: TintIcon(icon: icon, color: color, size: 48),
        horizontalTitleGap: AppSpacing.md,
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: line == null ? null : Text(line!),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      );
}
