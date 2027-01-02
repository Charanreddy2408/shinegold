import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import 'logo_shapes.dart';

/// The logo as shapes, sharp at any size: crescent, leaf, rays and name.
///
/// With [grown] it puts itself together as that runs from 0 to 1: the crescent
/// grows from its stem, the small leaf opens, the rays come out one after the
/// other and the name lights up along the curve. Last, light runs over the
/// whole of it once, as over metal turned in the sun.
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

/// The logo, flying from its place on one page to its place on the next.
class FlyingLogo extends StatelessWidget {
  const FlyingLogo({
    super.key,
    required this.size,
    this.grown = kAlwaysCompleteAnimation,
    this.way = FlyingLogo,
  });

  final double size;
  final Animation<double> grown;

  /// It flies between two pages that name the same one.
  final Object way;

  /// From the opening into the corner of the first page.
  static const Object home = (FlyingLogo, 'home');

  @override
  Widget build(BuildContext context) => Hero(
        tag: way,
        // When the page it flies to is replaced on the way, such as by a
        // sign-in that is already answered, nobody takes the copy away. So it
        // goes by itself.
        flightShuttleBuilder: (_, __, ___, ____, _____) =>
            TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: AppMotion.reveal + AppMotion.quick,
          builder: (_, done, child) =>
              done < 1 ? child! : const SizedBox.shrink(),
          child: FittedBox(child: ShineLogo(size: size)),
        ),
        child: ShineLogo(size: size, grown: grown),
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
    final shine = (t - 0.66) / 0.34;
    final shining = shine > 0 && shine < 1;
    if (shining) {
      canvas.saveLayer((Offset.zero & size).inflate(4), Paint());
    } else {
      canvas.save();
    }
    canvas.scale(size.shortestSide / _side);

    final body = _part(t, 0, 0.62, Curves.easeOutCubic);
    if (body < 1) {
      canvas
        ..saveLayer(const Rect.fromLTWH(-80, -80, 808, 808), Paint())
        ..save()
        ..translate(_root.dx, _root.dy)
        ..rotate(0.32 * (1 - body))
        ..translate(-_root.dx, -_root.dy);
    }
    canvas.drawPath(_body, Paint()..shader = _bodyLight);
    if (body < 1) {
      // Comes out of the light from its stem up, with a soft edge.
      final reach = 1 + 860 * body;
      canvas
        ..restore()
        ..drawRect(
          const Rect.fromLTWH(-80, -80, 808, 808),
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = RadialGradient(
              colors: [
                Colors.white.withValues(alpha: math.min(1, body * 4)),
                const Color(0x00FFFFFF),
              ],
              stops: const [0.68, 1],
            ).createShader(Rect.fromCircle(center: _root, radius: reach)),
        )
        ..restore();
    }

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
    if (shining) _runLight(canvas, Curves.easeInOut.transform(shine));
    canvas.restore();
  }

  /// A band of light from the lower left to the upper right, only where the
  /// logo is.
  static void _runLight(Canvas canvas, double at) {
    const whole = Rect.fromLTWH(-8, -8, _side + 16, _side + 16);
    final middle = -0.3 + 1.6 * at;
    canvas.drawRect(
      whole,
      Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: const [
            Color(0x00FFF9DC),
            Color(0x66FFF3B0),
            Color(0xF2FFFFFF),
            Color(0x66FFF3B0),
            Color(0x00FFF9DC),
          ],
          stops: [
            for (final off in const [-0.24, -0.08, 0.0, 0.06, 0.2])
              (middle + off).clamp(0.0, 1.0),
          ],
        ).createShader(whole),
    );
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
