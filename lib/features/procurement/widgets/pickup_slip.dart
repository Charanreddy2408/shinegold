import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/shine_logo.dart';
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

    Widget line(String name, String value, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: Text(
                  name,
                  style: strong ? text.titleMedium : text.bodyMedium,
                ),
              ),
              Text(
                value,
                style: strong ? text.titleLarge : text.titleSmall,
              ),
            ],
          ),
        );

    return PhysicalShape(
      clipper: const _TornEdge(),
      color: AppColors.surfaceCard,
      elevation: 3,
      shadowColor: const Color(0x66084526),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xxxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: AppSpacing.md,
              children: [
                const ShineLogo(size: 44),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.weighingSlip, style: text.titleMedium),
                      Text(
                        [
                          if (pickup.number.isNotEmpty) pickup.number,
                          dayName(context, w.at),
                          clockTime(w.at),
                        ].join(' · '),
                        style: text.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const _Dashes(),
            Text(pickup.farmerName, style: text.titleMedium),
            Text(
              '${pickup.farmName} · ${pickup.crop}',
              style: text.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            line(
              l10n.cratesOnScale(w.crates.length),
              l10n.kgAmount(kilos(gross)),
            ),
            if (gross > w.netKg)
              line(l10n.emptyCrates,
                  '− ${l10n.kgAmount(kilos(gross - w.netKg))}'),
            if (w.cut > 0)
              line(
                '${reasonOf(l10n, w.cutReason)}, ${kilos(w.cut)}%',
                '− ${l10n.kgAmount(kilos(_round(w.cutKg)))}',
              ),
            line(l10n.weightPaid, l10n.kgAmount(kilos(_round(w.paidKg)))),
            line(
              l10n.gradeName(w.grade.letter),
              w.rate == 0 ? l10n.priceToCome : l10n.perKg(rupees(w.rate)),
            ),
            const _Dashes(),
            line(
              forFarmer ? l10n.youGet : l10n.toPayFarmer,
              pickup.amount == 0 ? l10n.priceToCome : rupees(pickup.amount),
              strong: true,
            ),
            if (pickup.reference != null)
              line(l10n.stagePaid, l10n.referenceNumber(pickup.reference!)),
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
        ),
      ),
    );
  }

  static double _round(double kg) => (kg * 10).round() / 10;
}

class _Dashes extends StatelessWidget {
  const _Dashes();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: SizedBox(
          height: 1.5,
          width: double.infinity,
          child: CustomPaint(painter: _DashPainter()),
        ),
      );
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final dash = Paint()
      ..color = AppColors.field
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;
    for (var x = 2.0; x < size.width; x += 10) {
      canvas.drawLine(
          Offset(x, 0), Offset(math.min(x + 4, size.width), 0), dash);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

/// Round corners on top; at the bottom the edge the tear left.
class _TornEdge extends CustomClipper<Path> {
  const _TornEdge();

  @override
  Path getClip(Size size) {
    const corner = Radius.circular(AppSpacing.radiusMd), deep = 7.0;
    final teeth = math.max(8, (size.width / 14).round());
    final each = size.width / teeth;
    final path = Path()
      ..moveTo(0, corner.y)
      ..arcToPoint(Offset(corner.x, 0), radius: corner)
      ..lineTo(size.width - corner.x, 0)
      ..arcToPoint(Offset(size.width, corner.y), radius: corner)
      ..lineTo(size.width, size.height - deep);
    for (var i = teeth; i > 0; i--) {
      path
        ..lineTo(each * (i - 0.5), size.height)
        ..lineTo(each * (i - 1), size.height - deep);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornEdge old) => false;
}
