import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/farm.dart';
import '../utils/cramped.dart';
import 'farm_mark.dart';
import 'shine_card.dart';

/// One farm on one line, for short lists inside a [RowGroup].
class FarmRow extends StatelessWidget {
  const FarmRow({
    super.key,
    required this.id,
    required this.name,
    required this.onTap,
    this.farm,
    this.line = '',
    this.trailing = '',
    this.onTouch,
    this.hero = true,
  });

  final String id;
  final String name;

  /// The farm itself when we have it, for its land shape or photo.
  final Farm? farm;
  final String line;

  /// The number to compare down the list, such as a distance or a date.
  final String trailing;
  final VoidCallback? onTap;
  final VoidCallback? onTouch;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // With large text the number moves under the name instead of squeezing it.
    final stacked = isCramped(context);
    final below = [
      if (stacked && trailing.isNotEmpty) trailing,
      if (line.isNotEmpty) line,
    ].join(' · ');
    return Listener(
      onPointerDown: onTouch == null ? null : (_) => onTouch!(),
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
                  FarmMark(
                    farmId: id,
                    name: name,
                    boundary: farm?.boundary ?? const [],
                    photoUrl: farm?.photoUrls.firstOrNull,
                    size: 48,
                    hero: hero,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: text.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (below.isNotEmpty)
                          Text(
                            below,
                            style: text.bodyMedium,
                            maxLines: stacked ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  if (!stacked && trailing.isNotEmpty) ...[
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      trailing,
                      style: text.labelLarge?.copyWith(color: AppColors.ink),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rows that belong together, in one card with hairlines between them.
class RowGroup extends StatelessWidget {
  const RowGroup({
    super.key,
    required this.children,
    this.indent = 76,
    this.margin = const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
  });

  final List<Widget> children;

  /// Where the hairlines start, so they line up with the text.
  final double indent;

  /// The page edge. None inside a sheet, which has its own.
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: ShineCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) Divider(height: 1, indent: indent),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
