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
        ..addOval(Rect.fromCircle(center: center, radius: outer * 0.74))
        ..addOval(
          Rect.fromCircle(
            center: center + Offset(outer * 0.045, -outer * 0.045),
            radius: outer * 0.665,
          ),
        ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [AppColors.leaf, Color(0xFF62B738), AppColors.sun],
        ).createShader(Rect.fromCircle(center: center, radius: outer * 0.74)),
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

    final step = math.pi * 2 / total;
    final half = math.min(step * 0.28, 0.13);
    for (var i = 0; i < total; i++) {
      final angle = top + step * i;
      final fill = (lit - i).clamp(0.0, 1.0);
      Offset at(double radius, double a) =>
          center + Offset(math.cos(a), math.sin(a)) * radius;
      final ray = Path()
        ..moveTo(at(outer * 0.81, angle - half).dx,
            at(outer * 0.81, angle - half).dy)
        ..lineTo(at(outer, angle).dx, at(outer, angle).dy)
        ..lineTo(at(outer * 0.81, angle + half).dx,
            at(outer * 0.81, angle + half).dy)
        ..close();
      if (fill > 0) {
        canvas
          ..drawPath(
            ray,
            Paint()..color = AppColors.sun.withValues(alpha: fill),
          )
          ..drawPath(
            ray,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..strokeJoin = StrokeJoin.round
              ..color = Color.lerp(unlit, AppColors.sunRim, fill)!,
          );
      } else {
        // An outline, so finished and waiting differ by shape and not only
        // by colour.
        canvas.drawPath(
          ray,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..strokeJoin = StrokeJoin.round
            ..color = unlit,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DayRingPainter old) =>
      old.lit != lit || old.total != total;
}
