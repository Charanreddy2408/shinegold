import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';

/// Work going on inside a button or a row: the rays of the logo's sun light up
/// one after another. Whole pages use skeletons instead.
class SunLoader extends StatefulWidget {
  const SunLoader({super.key, this.size = 22, this.color});

  final double size;

  /// The colour of the icons around it when left out.
  final Color? color;

  @override
  State<SunLoader> createState() => _SunLoaderState();
}

class _SunLoaderState extends State<SunLoader>
    with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppMotion.reduced(context) ? _turn.stop() : _turn.repeat();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _RaysPainter(
            _turn,
            widget.color ?? IconTheme.of(context).color ?? Colors.black,
          ),
        ),
      );
}

class _RaysPainter extends CustomPainter {
  _RaysPainter(this.turn, this.color) : super(repaint: turn);

  final Animation<double> turn;
  final Color color;

  static const _rays = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    final paint = Paint();
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..drawCircle(Offset.zero, r * 0.34, paint..color = color);
    // A drop: round towards the sun, pointed away from it.
    final ray = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(r * 0.17, -r * 0.62, 0, -r * 0.52)
      ..quadraticBezierTo(-r * 0.17, -r * 0.62, 0, -r)
      ..close();
    for (var i = 0; i < _rays; i++) {
      final since = (turn.value - i / _rays) % 1;
      canvas.drawPath(
        ray,
        paint
          ..color = color.withValues(alpha: 0.2 + 0.8 * math.pow(1 - since, 2)),
      );
      canvas.rotate(2 * math.pi / _rays);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => old.color != color;
}
