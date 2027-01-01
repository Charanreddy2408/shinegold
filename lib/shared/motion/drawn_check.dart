import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';

/// It worked: a round spot fills and the tick draws itself in one stroke.
class DrawnCheck extends StatelessWidget {
  const DrawnCheck({super.key, this.size = 72, this.color = AppColors.leaf});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: AppMotion.reduced(context)
            ? Duration.zero
            : AppMotion.land + AppMotion.quick,
        builder: (_, t, __) => CustomPaint(
          size: Size.square(size),
          painter: _CheckPainter(t, color),
        ),
      );
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter(this.t, this.color);

  final double t;
  final Color color;

  static const _spot = Interval(0, 0.55, curve: AppMotion.easeOut);
  static const _tick = Interval(0.3, 1, curve: AppMotion.easeOut);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final spot = _spot.transform(t);
    canvas.drawCircle(
      size.center(Offset.zero),
      s / 2 * (0.8 + 0.2 * spot),
      Paint()..color = color.withValues(alpha: spot),
    );
    final way = Path()
      ..moveTo(s * 0.29, s * 0.52)
      ..lineTo(s * 0.44, s * 0.67)
      ..lineTo(s * 0.72, s * 0.36);
    final line = way.computeMetrics().first;
    canvas.drawPath(
      line.extractPath(0, line.length * _tick.transform(t)),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.085
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t || old.color != color;
}
