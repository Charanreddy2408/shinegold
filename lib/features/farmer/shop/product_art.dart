import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/farmer_app.dart';

/// What a product comes in, as far as its pack size tells.
enum ProductPack {
  sack,
  bottle,
  pouch;

  static final _liquid = RegExp(
    r'\d\s*(ml|l|lt|ltr|litre|liter)s?\b|లీ|ಲೀ|మి\.?లీ|ಮಿ\.?ಲೀ',
    caseSensitive: false,
  );
  static final _kilos = RegExp(r'(\d+(?:\.\d+)?)\s*(kg|కిలో|కేజీ|ಕೆಜಿ|ಕೆ\.ಜಿ)',
      caseSensitive: false);

  static ProductPack of(String pack) {
    if (_liquid.hasMatch(pack)) return bottle;
    final kg = double.tryParse(_kilos.firstMatch(pack)?.group(1) ?? '') ?? 0;
    return kg >= 10 ? sack : pouch;
  }
}

/// A product without a photo, drawn as the sack, bottle or pouch it comes in.
/// The colour is the product's own, so two sacks are still told apart.
class ProductArt extends StatelessWidget {
  const ProductArt(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.infinite,
        painter: _PackPainter(
          ProductPack.of(product.pack),
          AppColors.identity(product.name),
          isBug: product.category == ProductCategory.bioPesticide,
        ),
      );
}

class _PackPainter extends CustomPainter {
  const _PackPainter(this.pack, this.color, {required this.isBug});

  final ProductPack pack;
  final Color color;

  /// Works against insects; otherwise it feeds the plant.
  final bool isBug;

  static const _cream = Color(0xFFFFF7E3);
  static const _jute = Color(0xFFEBD2A0);
  static const _juteDark = Color(0xFFCFAE70);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.9)!,
            Color.lerp(color, Colors.white, 0.74)!,
          ],
        ).createShader(Offset.zero & size),
    );
    // Drawn in a square of 100, standing a little below the middle.
    final s = size.shortestSide * 0.86 / 100;
    canvas
      ..save()
      ..translate(size.width / 2 - 50 * s, size.height / 2 - 50 * s)
      ..scale(s)
      ..drawOval(
        Rect.fromCenter(
          center: const Offset(50, 93),
          width: pack == ProductPack.bottle ? 46 : 72,
          height: 9,
        ),
        Paint()..color = color.withValues(alpha: 0.22),
      );
    switch (pack) {
      case ProductPack.sack:
        _sack(canvas);
      case ProductPack.bottle:
        _bottle(canvas);
      case ProductPack.pouch:
        _pouch(canvas);
    }
    canvas.restore();
  }

  static Paint _shaded(Color light, Color dark, Rect over) => Paint()
    ..shader = LinearGradient(colors: [light, dark]).createShader(over);

  void _sack(Canvas canvas) {
    const box = Rect.fromLTWH(18, 8, 64, 84);
    final body = Path()
      ..moveTo(24, 22)
      ..cubicTo(14, 44, 16, 72, 21, 90)
      ..quadraticBezierTo(50, 96, 79, 90)
      ..cubicTo(84, 72, 86, 44, 76, 22)
      ..quadraticBezierTo(50, 28, 24, 22)
      ..close();
    canvas
      // The gathered top above the string.
      ..drawPath(
        Path()
          ..moveTo(27, 22)
          ..lineTo(20, 8)
          ..quadraticBezierTo(35, 13, 50, 9)
          ..quadraticBezierTo(65, 13, 80, 8)
          ..lineTo(73, 22)
          ..quadraticBezierTo(50, 28, 27, 22)
          ..close(),
        Paint()..color = _juteDark,
      )
      ..drawPath(body, _shaded(_jute, _juteDark, box))
      ..save()
      ..clipPath(body)
      ..drawRect(
        const Rect.fromLTWH(10, 42, 80, 34),
        _shaded(Color.lerp(color, Colors.white, 0.18)!, color, box),
      )
      ..restore()
      ..drawPath(
        Path()
          ..moveTo(25, 22)
          ..quadraticBezierTo(50, 29, 75, 22),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3.4
          ..color = color,
      );
    _sign(canvas, const Offset(50, 59), 12, Colors.white);
  }

  void _bottle(Canvas canvas) {
    const box = Rect.fromLTWH(30, 24, 40, 68);
    final body = Path()
      ..moveTo(42, 20)
      ..lineTo(42, 27)
      ..cubicTo(42, 33, 30, 34, 30, 44)
      ..lineTo(30, 86)
      ..quadraticBezierTo(30, 92, 36, 92)
      ..lineTo(64, 92)
      ..quadraticBezierTo(70, 92, 70, 86)
      ..lineTo(70, 44)
      ..cubicTo(70, 34, 58, 33, 58, 27)
      ..lineTo(58, 20)
      ..close();
    canvas
      ..drawPath(
        body,
        _shaded(Color.lerp(color, Colors.white, 0.3)!, color, box),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(39, 6, 22, 15),
          const Radius.circular(3.5),
        ),
        Paint()..color = AppColors.sun,
      )
      ..drawRect(const Rect.fromLTWH(30, 49, 40, 31), Paint()..color = _cream)
      // Light down one side.
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(34, 42, 3.4, 46),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0x59FFFFFF),
      );
    _sign(canvas, const Offset(50, 64.5), 11, color);
  }

  void _pouch(Canvas canvas) {
    const box = Rect.fromLTWH(22, 10, 56, 82);
    canvas
      ..drawPath(
        Path()
          ..moveTo(24, 12)
          ..lineTo(76, 12)
          ..cubicTo(74, 36, 80, 64, 78, 88)
          ..quadraticBezierTo(50, 97, 22, 88)
          ..cubicTo(20, 64, 26, 36, 24, 12)
          ..close(),
        _shaded(Color.lerp(color, Colors.white, 0.22)!, color, box),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(23, 10, 54, 8),
          const Radius.circular(2),
        ),
        Paint()..color = Color.lerp(color, Colors.black, 0.18)!,
      )
      ..drawCircle(const Offset(50, 55), 21, Paint()..color = _cream);
    _sign(canvas, const Offset(50, 55), 13, color);
  }

  void _sign(Canvas canvas, Offset at, double r, Color on) {
    final fill = Paint()..color = on;
    final line = Paint()
      ..color = on
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * 0.17;
    canvas
      ..save()
      ..translate(at.dx, at.dy);
    if (isBug) {
      for (final side in const [-1.0, 1.0]) {
        for (final (y, up) in const [(-0.25, -0.3), (0.15, 0.0), (0.5, 0.35)]) {
          canvas.drawLine(
            Offset(side * r * 0.35, y * r),
            Offset(side * r * 0.95, (y + up) * r),
            line,
          );
        }
        canvas.drawLine(
          Offset(side * r * 0.15, -r * 0.7),
          Offset(side * r * 0.42, -r * 1.05),
          line,
        );
      }
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: Offset(0, r * 0.15),
            width: r * 1.05,
            height: r * 1.45,
          ),
          fill,
        )
        ..drawCircle(Offset(0, -r * 0.62), r * 0.33, fill);
    } else {
      canvas.drawLine(Offset(0, r), Offset(0, -r * 0.1), line);
      for (final (side, y, long) in const [
        (-1.0, 0.45, 0.95),
        (1.0, 0.2, 1.05),
      ]) {
        canvas.drawPath(
          Path()
            ..moveTo(0, y * r)
            ..quadraticBezierTo(
              side * long * r * 0.15,
              y * r - long * r,
              side * long * r,
              y * r - long * r * 0.95,
            )
            ..quadraticBezierTo(side * long * r, y * r, 0, y * r),
          fill,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PackPainter old) =>
      old.pack != pack || old.color != color || old.isBug != isBug;
}
