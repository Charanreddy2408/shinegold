import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/status_chip.dart';

/// Said before selling more: what the farmer still has to pay.
class OwesLine extends StatelessWidget {
  const OwesLine({super.key, required this.name, required this.paise});

  final String name;
  final int paise;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          0,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: ShineTag(
            label: context.l10n.stillOwes(name, rupees(paise)),
            tone: ShineTone.waiting,
            icon: Icons.schedule_rounded,
          ),
        ),
      );
}
