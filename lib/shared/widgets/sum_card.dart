import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../motion/rolling_number.dart';
import 'shine_card.dart';

/// A sum written out the way people do it on paper: the amounts, a line, and
/// what is left under it. A figure that changes rolls to its new value.
class SumCard extends StatelessWidget {
  const SumCard({
    super.key,
    required this.lines,
    required this.result,
    this.above,
  });

  /// Something to say before the sum, such as the rate.
  final String? above;
  final List<(String, String)> lines;
  final (String, String) result;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget line((String, String) entry, TextStyle? label, TextStyle? figure) =>
        MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: AppSpacing.lg,
            children: [
              Expanded(child: Text(entry.$1, style: label)),
              RollingNumber(entry.$2, style: figure),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ShineCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (above != null) ...[
              Text(above!, style: text.bodyLarge),
              const SizedBox(height: AppSpacing.sm),
            ],
            for (final (i, entry) in lines.indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              line(entry, text.bodyLarge, text.titleMedium),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Divider(height: 1),
            ),
            line(result, text.titleMedium, text.titleLarge),
          ],
        ),
      ),
    );
  }
}
