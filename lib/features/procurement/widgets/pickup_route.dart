import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/utils/l10n_ext.dart';

/// The way of a load as a road with four stops: planned, weighed, store, paid.
/// The gold stop is where it is now.
class PickupRoute extends StatelessWidget {
  const PickupRoute(this.stage, {super.key});

  final PickupStage stage;

  static const _stops = [
    (PickupStage.planned, Icons.event_rounded),
    (PickupStage.weighed, Icons.scale_rounded),
    (PickupStage.received, Icons.warehouse_rounded),
    (PickupStage.paid, Icons.currency_rupee_rounded),
  ];

  static String nameOf(AppLocalizations l10n, PickupStage stage) =>
      switch (stage) {
        PickupStage.planned => l10n.stagePlanned,
        PickupStage.weighed => l10n.stageWeighed,
        PickupStage.received => l10n.stageReceived,
        PickupStage.paid => l10n.stagePaid,
        PickupStage.cancelled => l10n.cancelledLabel,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final now = _stops.indexWhere((stop) => stop.$1 == stage);
    return Semantics(
      label: nameOf(l10n, stage),
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, (stop, icon)) in _stops.indexed)
            Expanded(
              child: Column(
                spacing: AppSpacing.xs,
                children: [
                  Row(
                    children: [
                      _Road(shown: i > 0, done: i <= now),
                      _Stop(
                        icon: i < now ? Icons.check_rounded : icon,
                        done: i < now || stage == PickupStage.paid,
                        now: i == now,
                      ),
                      _Road(shown: i < _stops.length - 1, done: i < now),
                    ],
                  ),
                  // Shrinks a little rather than break inside a word.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      nameOf(l10n, stop),
                      style: text.labelMedium?.copyWith(
                        color: i == now ? AppColors.ink : AppColors.textMuted,
                      ),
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

class _Road extends StatelessWidget {
  const _Road({required this.shown, required this.done});

  final bool shown;
  final bool done;

  @override
  Widget build(BuildContext context) => Expanded(
        child: SizedBox(
          height: 4,
          child: shown
              ? ColoredBox(color: done ? AppColors.leaf : AppColors.hairline)
              : null,
        ),
      );
}

class _Stop extends StatelessWidget {
  const _Stop({required this.icon, required this.done, required this.now});

  final IconData icon;
  final bool done;
  final bool now;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: done
              ? AppColors.leafGradient
              : now
                  ? AppColors.sunGradient
                  : null,
          color: done || now ? null : AppColors.surfaceSunken,
          boxShadow: now && !done ? AppColors.chosenShadow : null,
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Icon(
            icon,
            size: 20,
            color: done
                ? Colors.white
                : now
                    ? AppColors.ink
                    : AppColors.textMuted,
          ),
        ),
      );
}
