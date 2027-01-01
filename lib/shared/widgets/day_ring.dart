import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';

/// The logo's crescent and rays as today's progress: one ray for each farm due
/// today, lit when its visit is finished. Sits on the sky.
class DayRing extends StatelessWidget {
  const DayRing({
    super.key,
    required this.done,
    required this.total,
    required this.semanticLabel,
    this.size = 112,
    this.child,
  });

  /// Past this many the rays run together, so an arc shows the share instead.
  static const int maxRays = 24;

  final int done;
  final int total;
  final String semanticLabel;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final lit = done.clamp(0, total);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: lit.toDouble()),
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.sheet,
        curve: AppMotion.easeOut,
        builder: (_, value, child) => CustomPaint(
          size: Size.square(size),
          painter: _DayRingPainter(lit: value, total: total),
          child: SizedBox.square(
            dimension: size,
            child: Center(child: child),
          ),
        ),
        child: child,
      ),
    );
  }
}

class _DayRingPainter extends CustomPainter {
  const _DayRingPainter({required this.lit, required this.total});

  final double lit;
  final int total;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final unlit = AppColors.leaf.withValues(alpha: 0.55);
    const top = -math.pi / 2;

    // The crescent: thick at the lower left, tapering, as in the logo.
    // The inner circle lies wholly inside the outer one, so even-odd leaves
    // just the crescent.
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(Rect.fromCircle(center: center, radius: outer * 0.68))
        ..addOval(
          Rect.fromCircle(
            center: center + Offset(outer * 0.045, -outer * 0.045),
            radius: outer * 0.605,
          ),
        ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [AppColors.leaf, AppColors.lime, AppColors.sun],
        ).createShader(Rect.fromCircle(center: center, radius: outer * 0.68)),
    );

    if (total <= 0) return;

    if (total > DayRing.maxRays) {
      final rect = Rect.fromCircle(center: center, radius: outer * 0.9);
      final line = Paint()
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = outer * 0.1;
      canvas
        ..drawArc(rect, 0, math.pi * 2, false, line..color = AppColors.leaf.withValues(alpha: 0.18))
        ..drawArc(
          rect,
          top,
          math.pi * 2 * lit / total,
          false,
          line..color = AppColors.sunDeep,
        );
      return;
    }

    // As in the logo: round at the foot, sharp at the tip, some short and some
    // long. A ray is short while its farm waits and grows out when it is done,
    // so the two differ by shape and not only by colour.
    final step = math.pi * 2 / total;
    final foot = math.min(outer * 0.06, outer * 0.78 * step * 0.3);
    final wide = -outer * 0.74 - foot;
    for (var i = 0; i < total; i++) {
      final fill = (lit - i).clamp(0.0, 1.0);
      final tip = -outer * (0.9 + 0.1 * fill);
      final bend = wide + (tip - wide) * 0.35;
      final ray = Path()
        ..moveTo(0, tip)
        ..quadraticBezierTo(foot * 0.7, bend, foot, wide)
        ..arcToPoint(Offset(-foot, wide), radius: Radius.circular(foot))
        ..quadraticBezierTo(-foot * 0.7, bend, 0, tip)
        ..close();
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(step * i)
        ..drawPath(ray, Paint()..color = Color.lerp(unlit, AppColors.sun, fill)!);
      if (fill > 0) {
        canvas.drawPath(
          ray,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..strokeJoin = StrokeJoin.round
            ..color = AppColors.sunRim.withValues(alpha: fill),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_DayRingPainter old) =>
      old.lit != lit || old.total != total;
}
