import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// How something is doing, as a plant: upright and in flower at 1, bent over
/// and brown at 0. Always next to the word, never instead of it.
class PlantMark extends StatelessWidget {
  const PlantMark(this.health, {super.key, this.size = 40});

  final double health;
  final double size;

  /// What the usual answers of a scale stand for, by the code they are saved
  /// under, which is the same in every language. Null for any other.
  static double? healthOf(String answer) => const {
        'excellent': 1.0,
        'good': 0.7,
        'fair': 0.35,
        'average': 0.35,
        'poor': 0.0,
      }[answer.trim().toLowerCase()];

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _PlantPainter(health),
      );
}

class _PlantPainter extends CustomPainter {
  const _PlantPainter(this.health);

  final double health;

  static const _greens = [
    Color(0xFF9A6237),
    Color(0xFFC98A12),
    Color(0xFF4F9E3A),
    AppColors.leaf,
  ];
  static const _soil = Color(0xFFB98554);

  Color get _color {
    final at = health * (_greens.length - 1);
    final i = at.floor().clamp(0, _greens.length - 2);
    return Color.lerp(_greens[i], _greens[i + 1], at - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final color = _color;
    final tired = 1 - health;

    // The stem stands, leans, and at last hangs over.
    const foot = Offset(0.5, 0.9);
    final knee = Offset(0.5 + 0.02 * tired, lerpDouble(0.34, 0.5, tired)!);
    final tip = Offset(
      0.5 + 0.3 * math.pow(tired, 1.4),
      lerpDouble(0.2, 0.66, math.pow(tired, 1.3).toDouble())!,
    );
    Offset on(double t) =>
        foot * ((1 - t) * (1 - t)) + knee * (2 * t * (1 - t)) + tip * (t * t);

    canvas
      ..save()
      ..scale(s)
      ..drawPath(
        Path()
          ..moveTo(0.24, 0.94)
          ..quadraticBezierTo(0.5, 0.78, 0.76, 0.94)
          ..close(),
        Paint()..color = _soil,
      )
      ..drawPath(
        Path()
          ..moveTo(foot.dx, foot.dy)
          ..quadraticBezierTo(knee.dx, knee.dy, tip.dx, tip.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.055
          ..strokeCap = StrokeCap.round
          ..color = color,
      );

    // Leaves reach up while it is well and hang down when it is not.
    final lift = lerpDouble(1.15, -0.65, health)!;
    final length = lerpDouble(0.2, 0.31, health)!;
    for (final (t, big) in [
      (0.34, 1.0),
      if (health > 0.2) (0.62, 0.86),
      if (health > 0.6) (0.84, 0.66),
    ]) {
      for (final side in const [-1.0, 1.0]) {
        _leaf(canvas, on(t), side, lift, length * big, color);
      }
    }

    if (health > 0.9) {
      final petal = Paint()..color = AppColors.sun;
      for (var i = 0; i < 6; i++) {
        canvas.drawCircle(
          tip + Offset.fromDirection(i * math.pi / 3, 0.075),
          0.055,
          petal,
        );
      }
      canvas.drawCircle(tip, 0.05, Paint()..color = const Color(0xFFD97B00));
    } else {
      _leaf(canvas, on(0.97), 1, lift + 0.5 * tired, length * 0.8, color);
    }
    canvas.restore();
  }

  static void _leaf(
    Canvas canvas,
    Offset at,
    double side,
    double lift,
    double length,
    Color color,
  ) {
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..scale(side, 1)
      ..rotate(lift)
      ..drawPath(
        Path()
          ..quadraticBezierTo(length * 0.45, -length * 0.55, length, 0)
          ..quadraticBezierTo(length * 0.45, length * 0.4, 0, 0),
        Paint()..color = color,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_PlantPainter old) => old.health != health;
}
