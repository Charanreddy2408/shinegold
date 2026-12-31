import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';

/// A market scale. The needle goes to what is typed, so a slip of the finger,
/// 265 instead of 26.5, is seen before it is saved.
class WeighDial extends StatelessWidget {
  const WeighDial({super.key, required this.kg, required this.caption});

  final double kg;
  final String caption;

  /// The next round scale the weight fits on.
  static double scaleFor(double kg) => const [
        50.0,
        100.0,
        250.0,
        500.0,
        1000.0,
        5000.0
      ].firstWhere((top) => kg <= top, orElse: () => 10000);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final top = scaleFor(kg);
    return MergeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math.min(box.maxWidth, 300.0);
          return Center(
            child: SizedBox(
              width: width,
              height: width * 0.56,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: (kg / top).clamp(0.0, 1.0)),
                duration: AppMotion.reduced(context)
                    ? Duration.zero
                    : AppMotion.sheet,
                curve: AppMotion.easeOut,
                builder: (_, share, child) => CustomPaint(
                  painter: _DialPainter(
                    share,
                    top,
                    text.labelSmall!.copyWith(color: AppColors.textMuted),
                    MediaQuery.textScalerOf(context),
                  ),
                  child: child,
                ),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: FractionallySizedBox(
                    widthFactor: 0.56,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.l10n.kgAmount(kilos(kg)),
                            style: text.displaySmall,
                          ),
                          Text(caption, style: text.bodyMedium),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter(this.share, this.top, this.numbers, this.scaler);

  final double share;
  final double top;
  final TextStyle numbers;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 - 10;
    final hub = Offset(size.width / 2, r + 8);
    final ring = Rect.fromCircle(center: hub, radius: r);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      ring,
      math.pi,
      math.pi,
      false,
      line..color = AppColors.surfaceSunken,
    );
    if (share > 0) {
      canvas.drawArc(
        ring,
        math.pi,
        math.pi * share,
        false,
        line
          ..shader = const LinearGradient(
            colors: [AppColors.sunLight, AppColors.sun, AppColors.sunDeep],
          ).createShader(ring),
      );
    }
    final tick = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 20; i++) {
      final a = math.pi + math.pi * i / 20;
      final way = Offset(math.cos(a), math.sin(a));
      final big = i % 5 == 0;
      canvas.drawLine(
        hub + way * (r - 15),
        hub + way * (r - (big ? 25 : 20)),
        tick
          ..color = big ? AppColors.textSecondary : AppColors.field
          ..strokeWidth = big ? 2 : 1,
      );
      // On a small dial only the middle has room for its number.
      if (!big || i == 0 || i == 20 || (i != 10 && r < 118 * scaler.scale(1))) {
        continue;
      }
      final number = TextPainter(
        text: TextSpan(text: kilos(top * i / 20), style: numbers),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      number.paint(
        canvas,
        hub + way * (r - 36) - Offset(number.width / 2, number.height / 2),
      );
      number.dispose();
    }
    // The needle runs on the ring, clear of the number in the middle.
    final a = math.pi + math.pi * share;
    final way = Offset(math.cos(a), math.sin(a));
    final at = hub + way * r;
    canvas
      ..drawCircle(
        at.translate(0, 2),
        12,
        Paint()..color = const Color(0x3314251B),
      )
      ..drawCircle(at, 11.5, Paint()..color = Colors.white)
      ..drawCircle(at, 7, Paint()..color = AppColors.leaf);
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.share != share || old.top != top || old.scaler != scaler;
}
