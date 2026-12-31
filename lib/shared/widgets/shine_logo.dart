import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'logo_shapes.dart';

/// The logo as shapes, sharp at any size: crescent, leaf, rays and name.
///
/// With [grown] it puts itself together as that runs from 0 to 1: the crescent
/// grows from its stem, the small leaf opens, the rays come out one after the
/// other and the name lights up along the curve.
class ShineLogo extends StatelessWidget {
  const ShineLogo({
    super.key,
    this.size = 120,
    this.grown = kAlwaysCompleteAnimation,
  });

  final double size;
  final Animation<double> grown;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'Shine Gold',
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.square(size),
            painter: _LogoPainter(grown),
          ),
        ),
      );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.grown) : super(repaint: grown);

  final Animation<double> grown;

  static const _side = 648.0;

  /// Where the crescent's stem starts and the small leaf is joined.
  static const _root = Offset(205, 575);
  static const _joint = Offset(128, 522);
  static const _sun = Offset(257, 344);

  static final Path _body = _read(logoBody);
  static final Path _bud = _read(logoBud);
  static final List<_Ray> _rays = [for (final r in logoRays) _Ray(_read(r))];
  static final List<Path> _name = [for (final n in logoName) _read(n)];

  static Path _read(String shape) {
    final path = Path()..fillType = PathFillType.evenOdd;
    for (final outline in shape.split('|')) {
      final n = [for (final v in outline.split(' ')) double.parse(v)];
      path.moveTo(n[0], n[1]);
      for (var i = 2; i < n.length; i += 6) {
        path.cubicTo(n[i], n[i + 1], n[i + 2], n[i + 3], n[i + 4], n[i + 5]);
      }
      path.close();
    }
    return path;
  }

  static Shader _across(double from, double to, List<Color> colors) =>
      LinearGradient(colors: colors)
          .createShader(Rect.fromLTRB(from, 0, to, _side));

  static final _bodyLight = _across(60, 460, const [
    Color(0xFF046A38),
    Color(0xFF7DAB1E),
    Color(0xFFF6EA00),
  ]);
  static final _budLight =
      _across(10, 130, const [Color(0xFF046A38), Color(0xFF9BBE18)]);
  static final _nameLight =
      _across(0, 220, const [Color(0xFFF2A100), Color(0xFFFDBB12)]);

  /// How far one part is, when it starts at [from] and takes [length].
  static double _part(double t, double from, double length, Curve curve) =>
      curve.transform(((t - from) / length).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final t = grown.value.clamp(0.0, 1.0);
    if (t == 0) return;
    canvas
      ..save()
      ..scale(size.shortestSide / _side);

    final body = _part(t, 0, 0.62, Curves.easeOutCubic);
    canvas.save();
    if (body < 1) {
      canvas
        ..clipPath(
          Path()
            ..addOval(Rect.fromCircle(center: _root, radius: 30 + 640 * body)),
        )
        ..translate(_root.dx, _root.dy)
        ..rotate(0.32 * (1 - body))
        ..translate(-_root.dx, -_root.dy);
    }
    canvas
      ..drawPath(_body, Paint()..shader = _bodyLight)
      ..restore();

    final bud = _part(t, 0.24, 0.4, Curves.easeOutBack);
    if (bud > 0) {
      canvas
        ..save()
        ..translate(_joint.dx, _joint.dy)
        ..rotate(0.7 * (1 - bud))
        ..scale(0.5 + 0.5 * bud)
        ..translate(-_joint.dx, -_joint.dy)
        ..drawPath(
          _bud,
          Paint()
            ..shader = _budLight
            ..color = Colors.white.withValues(alpha: bud.clamp(0.0, 1.0)),
        )
        ..restore();
    }

    for (final (i, ray) in _rays.indexed) {
      final out = _part(t, 0.32 + i * 0.024, 0.34, Curves.easeOutBack);
      if (out <= 0) continue;
      canvas
        ..save()
        ..translate(_sun.dx, _sun.dy)
        ..scale(0.82 + 0.18 * out)
        ..translate(-_sun.dx, -_sun.dy)
        ..drawPath(
          ray.path,
          Paint()
            ..shader = ray.light
            ..color = Colors.white.withValues(alpha: out.clamp(0.0, 1.0)),
        )
        ..restore();
    }

    for (final (i, letter) in _name.indexed) {
      final lit = _part(t, 0.5 + i * 0.045, 0.22, Curves.easeOut);
      if (lit <= 0) continue;
      canvas.drawPath(
        letter,
        Paint()
          ..shader = _nameLight
          ..color = Colors.white.withValues(alpha: lit),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.grown != grown;
}

/// One ray, with its light running from the round end to the point.
class _Ray {
  _Ray(this.path) {
    final middle = path.getBounds().center;
    final along = middle - _LogoPainter._sun;
    final way = along / along.distance;
    final reach = path.getBounds().longestSide / 2;
    final from = middle - way * reach, to = middle + way * reach;
    light = _light(from, to, const [
      Color(0xFFF2E600),
      Color(0xFFA9C41A),
      Color(0xFF1C7A3A),
      Color(0xFF046A38),
    ]);
  }

  final Path path;
  late final Shader light;

  static Shader _light(Offset from, Offset to, List<Color> colors) =>
      LinearGradient(
        colors: colors,
        transform: GradientRotation((to - from).direction),
      ).createShader(
        Rect.fromCenter(
          center: (from + to) / 2,
          width: math.max(1, (to - from).distance),
          height: 1,
        ),
      );
}
