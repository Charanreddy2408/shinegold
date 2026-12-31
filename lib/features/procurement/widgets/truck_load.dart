import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';

/// The Shine Gold truck, one crate on it for every crate weighed. Crates still
/// expected are outlines, so how far along the work is can be seen from an
/// arm's length away. A new crate drops into its place.
class TruckLoad extends StatelessWidget {
  const TruckLoad({
    super.key,
    required this.crates,
    this.expected = 0,
    this.height = 120,
    this.label,
  });

  final int crates;

  /// How many crates there will be in all.
  final int expected;
  final double height;

  /// The picture in words, for a screen reader.
  final String? label;

  /// What fits on the truck. More are not drawn.
  static const most = 21;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        image: true,
        excludeSemantics: true,
        child: SizedBox(
          height: height,
          width: height * 2.1,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: math.min(crates, most).toDouble()),
            duration: AppMotion.reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 420),
            curve: AppMotion.easeOut,
            builder: (_, on, __) => RepaintBoundary(
              child: CustomPaint(
                painter: _TruckPainter(on, math.min(expected, most)),
              ),
            ),
          ),
        ),
      );
}

class _TruckPainter extends CustomPainter {
  const _TruckPainter(this.on, this.expected);

  /// Whole crates standing on the truck; the fraction is one still falling.
  final double on;
  final int expected;

  static const _across = 7;
  static const _wood = Color(0xFFD9A05F);
  static const _woodDark = Color(0xFFB07B4A);
  static const _fruits = [
    Color(0xFFF7AE00),
    Color(0xFF3FAE62),
    Color(0xFFD2482C),
    Color(0xFFFFC72C),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a field of 210 by 100.
    canvas
      ..save()
      ..scale(size.width / 210, size.height / 100);

    _shadow(canvas);
    for (var i = 0; i < expected; i++) {
      if (i >= on.floor()) _ghost(canvas, _place(i));
    }
    for (var i = 0; i < on.ceil(); i++) {
      final here = (on - i).clamp(0.0, 1.0);
      _crate(canvas, _place(i).translate(0, -(1 - here) * 26), here, i);
    }
    _body(canvas);
    canvas.restore();
  }

  static Rect _place(int i) {
    const w = 18.6, h = 15.0;
    return Rect.fromLTWH(
      8 + (i % _across) * (w + 0.8),
      58 - (i ~/ _across) * (h + 0.8),
      w,
      h,
    );
  }

  void _shadow(Canvas canvas) => canvas.drawOval(
        const Rect.fromLTWH(6, 93, 196, 7),
        Paint()..color = const Color(0x2614251B),
      );

  void _ghost(Canvas canvas, Rect at) => canvas.drawRRect(
        RRect.fromRectAndRadius(at.deflate(0.8), const Radius.circular(2.5)),
        Paint()
          ..color = const Color(0x6614251B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );

  void _crate(Canvas canvas, Rect at, double here, int i) {
    double seen(double alpha) => alpha * math.min(1, here * 1.6);
    final fruit = Paint()
      ..color =
          _fruits[(i * 5 + i ~/ 7) % _fruits.length].withValues(alpha: seen(1));
    for (var f = 0; f < 3; f++) {
      canvas.drawCircle(
        Offset(at.left + 4 + f * 5.3, at.top + 3.4),
        3.1,
        fruit,
      );
    }
    final box = Rect.fromLTRB(at.left, at.top + 3.6, at.right, at.bottom);
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(1.8)),
      Paint()..color = _wood.withValues(alpha: seen(1)),
    );
    final slat = Paint()
      ..color = _woodDark.withValues(alpha: seen(0.75))
      ..strokeWidth = 0.9;
    for (var y = 1; y < 3; y++) {
      final h = box.top + box.height * y / 3;
      canvas.drawLine(Offset(box.left, h), Offset(box.right, h), slat);
    }
    for (final x in [box.left + 2.6, box.right - 2.6]) {
      canvas.drawLine(Offset(x, box.top), Offset(x, box.bottom), slat);
    }
  }

  void _body(Canvas canvas) {
    final leaf = Paint()
      ..shader = AppColors.leafGradient
          .createShader(const Rect.fromLTWH(144, 30, 62, 56));
    // The bed.
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(4, 73.5, 144, 10),
          const Radius.circular(3),
        ),
        Paint()..color = AppColors.leafDeep,
      )
      ..drawRect(
        const Rect.fromLTWH(4, 76.5, 144, 2),
        Paint()..color = AppColors.sun,
      );
    // The cab, its window, its lamp and its door.
    final cab = Path()
      ..moveTo(150, 84)
      ..lineTo(150, 38)
      ..quadraticBezierTo(150, 32, 156, 32)
      ..lineTo(178, 32)
      ..quadraticBezierTo(184, 32, 187, 38)
      ..lineTo(195, 55)
      ..quadraticBezierTo(205, 57, 205, 66)
      ..lineTo(205, 84)
      ..close();
    canvas
      ..drawPath(cab, leaf)
      ..drawPath(
        Path()
          ..moveTo(166, 38)
          ..lineTo(177, 38)
          ..quadraticBezierTo(181, 38, 183, 42)
          ..lineTo(189, 55)
          ..lineTo(166, 55)
          ..close(),
        Paint()..color = const Color(0xFFD8F2FA),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(200, 64, 6, 8),
          const Radius.circular(2),
        ),
        Paint()..color = AppColors.sun,
      )
      ..drawLine(
        const Offset(161, 62),
        const Offset(167, 62),
        Paint()
          ..color = AppColors.sunLight
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    for (final x in const [32.0, 58.0, 178.0]) {
      final hub = Offset(x, 86);
      canvas
        ..drawCircle(hub, 11, Paint()..color = const Color(0xFF26352C))
        ..drawCircle(hub, 5, Paint()..color = const Color(0xFFE3EAE4))
        ..drawCircle(hub, 1.8, Paint()..color = AppColors.sunDeep);
    }
  }

  @override
  bool shouldRepaint(_TruckPainter old) =>
      old.on != on || old.expected != expected;
}
