import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/motion/rolling_number.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import 'weigh_answers.dart';

/// The load so far, over the button and always in sight. The weight rolls on
/// with each crate. Away while the truck is empty.
class CrateBar extends StatelessWidget {
  const CrateBar({super.key, required this.answers});

  final WeighAnswers answers;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return AnimatedSize(
      duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.quick,
      curve: AppMotion.easeOut,
      alignment: Alignment.topCenter,
      child: answers.crates.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                spacing: AppSpacing.lg,
                children: [
                  Expanded(
                    child: Text(
                      l10n.cratesOnTruck(answers.crates.length),
                      style: text.bodyLarge,
                    ),
                  ),
                  RollingNumber(
                    l10n.kgAmount(kilos(answers.netKg)),
                    style: text.titleLarge,
                  ),
                ],
              ),
            ),
    );
  }
}
