import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/paper_slip.dart';
import 'signature_pad.dart';

/// The weighing slip, torn off the roll: what went on the scale, what came off
/// it, the price, and the farmer's name under it. The same on the executive's
/// phone, the office's and the farmer's.
class PickupSlip extends StatelessWidget {
  const PickupSlip({
    super.key,
    required this.pickup,
    this.signed = true,
    this.forFarmer = false,
  });

  final Pickup pickup;

  /// Leaves out the signature, while it is still being asked for.
  final bool signed;

  /// The farmer reads it themselves.
  final bool forFarmer;

  static String reasonOf(AppLocalizations l10n, CutReason? reason) =>
      switch (reason) {
        CutReason.wet => l10n.cutWet,
        CutReason.damaged => l10n.cutDamaged,
        CutReason.dirt => l10n.cutDirt,
        CutReason.unripe => l10n.cutUnripe,
        null => l10n.cutOther,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final w = pickup.weighing;
    if (w == null) return const SizedBox.shrink();
    final gross = w.crates.fold<double>(0, (kg, c) => kg + c.gross);
    final ink = w.signature;

    return PaperSlip(
      title: l10n.weighingSlip,
      line: [
        if (pickup.number.isNotEmpty) pickup.number,
        dayName(context, w.at),
        clockTime(w.at),
      ].join(' · '),
      children: [
        Text(pickup.farmerName, style: text.titleMedium),
        Text(
          '${pickup.farmName} · ${pickup.crop}',
          style: text.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        SlipLine(
          l10n.cratesOnScale(w.crates.length),
          l10n.kgAmount(kilos(gross)),
        ),
        if (gross > w.netKg)
          SlipLine(l10n.emptyCrates,
              '− ${l10n.kgAmount(kilos(gross - w.netKg))}'),
        if (w.cut > 0)
          SlipLine(
            '${reasonOf(l10n, w.cutReason)}, ${kilos(w.cut)}%',
            '− ${l10n.kgAmount(kilos(_round(w.cutKg)))}',
          ),
        SlipLine(l10n.weightPaid, l10n.kgAmount(kilos(_round(w.paidKg)))),
        SlipLine(
          l10n.gradeName(w.grade.letter),
          w.rate == 0 ? l10n.priceToCome : l10n.perKg(rupees(w.rate)),
        ),
        const SlipDashes(),
        SlipLine(
          forFarmer ? l10n.youGet : l10n.toPayFarmer,
          pickup.amount == 0 ? l10n.priceToCome : rupees(pickup.amount),
          strong: true,
        ),
        if (pickup.reference != null)
          SlipLine(l10n.stagePaid, l10n.referenceNumber(pickup.reference!)),
        if (signed && ink != null) ...[
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 84,
            child: CustomPaint(painter: InkPainter(ink.strokes)),
          ),
          const Divider(height: 1, color: AppColors.field),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.signedBy(pickup.farmerName),
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        ],
      ],
    );
  }

  static double _round(double kg) => (kg * 10).round() / 10;
}
