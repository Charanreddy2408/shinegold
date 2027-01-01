import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../utils/cramped.dart';
import 'balanced_text.dart';
import 'day_ring.dart';
import 'shine_buttons.dart';

/// What a home page opens with, straight on the sky: what matters now,
/// how far along it is, and the button that moves it on.
class RingCard extends StatelessWidget {
  const RingCard({
    super.key,
    required this.title,
    this.lines = const [],
    required this.done,
    required this.total,
    required this.ringLabel,
    this.below,
    this.button,
  });

  final String title;
  final List<String> lines;
  final int done;
  final int total;

  /// The ring in words, for a screen reader.
  final String ringLabel;

  /// Between the ring and the button: what the button is about.
  final Widget? below;
  final (IconData, String, VoidCallback)? button;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final large = isCramped(context);
    final digits = '$done/$total'.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: BalancedText(
                        title,
                        style: text.headlineMedium,
                      ),
                    ),
                    for (final line in lines)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          line,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyLarge,
                        ),
                      ),
                  ],
                ),
              ),
              if (total > 0) ...[
                const SizedBox(width: AppSpacing.lg),
                DayRing(
                  done: done,
                  total: total,
                  size: large ? 88 : 124,
                  semanticLabel: ringLabel,
                  child: Text(
                    '$done/$total',
                    textScaler: TextScaler.noScaling,
                    // Room for a few hundred farms inside the ring.
                    style: (large || digits > 5
                        ? digits > 6
                            ? text.labelLarge
                            : text.titleMedium
                        : text.titleLarge),
                  ),
                ),
              ],
            ],
          ),
          if (below != null) ...[
            const SizedBox(height: AppSpacing.md),
            below!,
          ],
          if (button case (final icon, final label, final onPressed)) ...[
            SizedBox(height: below == null ? AppSpacing.xl : AppSpacing.md),
            ShinePrimaryButton(
              icon: icon,
              label: label,
              onPressed: onPressed,
            ),
          ],
        ],
      ),
    );
  }
}
