import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import 'scene_pictures.dart';
import 'sky_field.dart';

/// What the weather is like in Shine Gold: a small scene for every state a
/// page can be in, so a problem is understood before it is read.
enum Weather {
  /// All is well: the sun is up.
  clear,

  /// No signal: a cloud in front of the sun.
  cloudy,

  /// The server is not answering: rain.
  storm,

  /// Being worked on: a spade in fresh soil.
  digging,

  /// Nothing at this address: a signpost.
  lost,

  /// Not for this person: a fence.
  fenced,
}

/// A window on the field in one kind of [weather]. With an [icon] it is what
/// rises in place of the sun, for a page that is only still empty.
class WeatherArt extends StatefulWidget {
  const WeatherArt(this.weather, {super.key, this.icon, this.height = 136});

  final Weather weather;
  final IconData? icon;
  final double height;

  @override
  State<WeatherArt> createState() => _WeatherArtState();
}

class _WeatherArtState extends State<WeatherArt>
    with SingleTickerProviderStateMixin {
  late final _wind = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  /// One small thing moves, and only where it says something.
  bool get _moves => switch (widget.weather) {
        Weather.cloudy || Weather.storm => true,
        _ => false,
      };

  void _start() {
    if (!_moves || AppMotion.reduced(context)) {
      _wind
        ..stop()
        ..value = 0.25;
    } else if (!_wind.isAnimating) {
      // A few rounds are enough to be noticed; after that the battery rests.
      unawaited(_wind.repeat(count: 5).orCancel.catchError((_) {}));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  @override
  void didUpdateWidget(WeatherArt old) {
    super.didUpdateWidget(old);
    if (old.weather != widget.weather) _start();
  }

  @override
  void dispose() {
    _wind.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = widget.icon;
    final frame = widget.height * 0.035;
    return ExcludeSemantics(
      child: Container(
        height: widget.height,
        width: widget.height * 1.4,
        padding: EdgeInsets.all(frame),
        decoration: ShapeDecoration(
          color: AppColors.surfaceCard,
          shape: _arch(widget.height),
          shadows: AppColors.cardShadow,
        ),
        child: ClipPath(
          clipper: ShapeBorderClipper(shape: _arch(widget.height - frame * 2)),
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _WeatherPainter(
                widget.weather,
                // A lit window, also at night.
                switch (SkyMoment.now) {
                  SkyMoment.night => SkyMoment.day,
                  final now => now,
                },
                _wind,
                withSun: icon == null,
              ),
              child: icon == null
                  ? null
                  : Align(
                      alignment: const Alignment(0, -0.18),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.sunGradient,
                          boxShadow: AppColors.chosenShadow,
                        ),
                        child: SizedBox.square(
                          dimension: widget.height * 0.44,
                          child: Icon(
                            icon,
                            size: widget.height * 0.22,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  /// A farmhouse window: an arch on top, soft corners at the sill.
  static ShapeBorder _arch(double height) => RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.elliptical(height * 0.7, height * 0.62),
          bottom: Radius.circular(height * 0.12),
        ),
      );
}

class _WeatherPainter extends CustomPainter {
  _WeatherPainter(this.weather, this.moment, this.wind, {required this.withSun})
      : super(repaint: wind);

  final Weather weather;
  final SkyMoment moment;
  final Animation<double> wind;
  final bool withSun;

  static const _wood = Color(0xFFB07B4A);
  static const _woodDark = Color(0xFF8A5B32);
  static const _soil = Color(0xFF9C6B43);

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final t = wind.value * 2 * math.pi;
    paintSky(canvas, size, moment, h);
    final sun = Offset(size.width / 2, h * 0.41);
    paintLight(
      canvas,
      sun,
      h * 0.95,
      moment,
      weather == Weather.storm ? 0.35 : 0.9,
      disc: withSun && weather != Weather.storm ? h * 0.17 : 0,
    );
    if (weather == Weather.cloudy) {
      _cloud(canvas, sun.translate(h * 0.1 + math.sin(t) * h * 0.05, h * 0.07),
          h * 0.34, Colors.white);
    }
    if (weather == Weather.storm) {
      final at = Offset(size.width / 2, h * 0.3);
      _rain(canvas, at, h);
      _cloud(canvas, at.translate(-h * 0.24, h * 0.02), h * 0.26,
          const Color(0xFFD9E0C4));
      _cloud(canvas, at.translate(math.sin(t) * h * 0.02, 0), h * 0.36,
          const Color(0xFFF7F8EA));
    }
    final wide = math.max(size.width, h * 0.4 * ScenePictures.shape);
    ScenePictures.instance.paintLand(
      canvas,
      Rect.fromLTWH(
        (size.width - wide) * 0.28,
        h * 0.56,
        wide,
        size.height - h * 0.56,
      ),
      moment,
    );
    final ground = Offset(size.width / 2, h * 0.86);
    switch (weather) {
      case Weather.digging:
        _spade(canvas, ground, h);
      case Weather.lost:
        _signpost(canvas, ground, h);
      case Weather.fenced:
        _fence(canvas, size, h);
      // The field is a real photo. Nothing is drawn on it for decoration.
      case Weather.cloudy || Weather.storm || Weather.clear:
        break;
    }
  }

  void _cloud(Canvas canvas, Offset at, double r, Color color) {
    final path = Path()
      ..addOval(Rect.fromCircle(center: at, radius: r * 0.52))
      ..addOval(Rect.fromCircle(
          center: at.translate(-r * 0.56, r * 0.16), radius: r * 0.36))
      ..addOval(Rect.fromCircle(
          center: at.translate(r * 0.58, r * 0.14), radius: r * 0.4))
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTRB(at.dx - r * 0.92, at.dy + r * 0.1, at.dx + r * 0.98,
            at.dy + r * 0.54),
        Radius.circular(r * 0.24),
      ));
    canvas
      ..drawPath(
        path.shift(Offset(0, r * 0.1)),
        Paint()..color = const Color(0x1F33493D),
      )
      ..drawPath(path, Paint()..color = color);
  }

  void _rain(Canvas canvas, Offset at, double h) {
    final drop = Paint()
      ..color = const Color(0xFF3E9650)
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 9; i++) {
      final fall = (wind.value * 6 + i * 0.37) % 1;
      final from = at.translate((i - 4) * h * 0.085, h * (0.14 + 0.34 * fall));
      canvas.drawLine(
        from,
        from.translate(-h * 0.015, h * 0.06),
        drop..color = drop.color.withValues(alpha: 1 - fall * 0.8),
      );
    }
  }

  void _spade(Canvas canvas, Offset ground, double h) {
    canvas
      ..save()
      ..translate(ground.dx + h * 0.06, ground.dy)
      ..rotate(0.22)
      ..drawLine(
        Offset(0, -h * 0.12),
        Offset(0, -h * 0.58),
        Paint()
          ..color = _wood
          ..strokeWidth = h * 0.045
          ..strokeCap = StrokeCap.round,
      )
      ..drawLine(
        Offset(-h * 0.075, -h * 0.6),
        Offset(h * 0.075, -h * 0.6),
        Paint()
          ..color = _woodDark
          ..strokeWidth = h * 0.05
          ..strokeCap = StrokeCap.round,
      )
      ..drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(-h * 0.1, -h * 0.2, h * 0.1, h * 0.08),
          topLeft: Radius.circular(h * 0.03),
          topRight: Radius.circular(h * 0.03),
          bottomLeft: Radius.circular(h * 0.1),
          bottomRight: Radius.circular(h * 0.1),
        ),
        Paint()..color = const Color(0xFF7F8B6A),
      )
      ..restore();
    final heap = Path()
      ..moveTo(ground.dx - h * 0.44, ground.dy + h * 0.08)
      ..quadraticBezierTo(ground.dx - h * 0.2, ground.dy - h * 0.14,
          ground.dx + h * 0.02, ground.dy)
      ..quadraticBezierTo(ground.dx + h * 0.2, ground.dy - h * 0.08,
          ground.dx + h * 0.36, ground.dy + h * 0.08)
      ..close();
    canvas.drawPath(heap, Paint()..color = _soil);
  }

  void _signpost(Canvas canvas, Offset ground, double h) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(ground.dx - h * 0.025, ground.dy - h * 0.6,
            ground.dx + h * 0.025, ground.dy + h * 0.02),
        Radius.circular(h * 0.02),
      ),
      Paint()..color = _woodDark,
    );
    for (final (side, y, color) in [
      (1.0, 0.52, _wood),
      (-1.0, 0.33, const Color(0xFFC79060)),
    ]) {
      final x = ground.dx - side * h * 0.1, top = ground.dy - h * y;
      canvas.drawPath(
        Path()
          ..moveTo(x, top)
          ..lineTo(x + side * h * 0.36, top)
          ..lineTo(x + side * h * 0.44, top + h * 0.07)
          ..lineTo(x + side * h * 0.36, top + h * 0.14)
          ..lineTo(x, top + h * 0.14)
          ..close(),
        Paint()
          ..color = color
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  void _fence(Canvas canvas, Size size, double h) {
    final rail = Paint()..color = _wood;
    for (final y in const [0.66, 0.8]) {
      canvas.drawRect(Rect.fromLTWH(0, h * y, size.width, h * 0.045), rail);
    }
    const posts = 7;
    for (var i = 0; i < posts; i++) {
      final x = size.width * (i + 0.5) / posts, w = h * 0.055;
      canvas.drawPath(
        Path()
          ..moveTo(x - w, h * 0.96)
          ..lineTo(x - w, h * 0.6)
          ..lineTo(x, h * 0.54)
          ..lineTo(x + w, h * 0.6)
          ..lineTo(x + w, h * 0.96)
          ..close(),
        Paint()..color = i.isEven ? const Color(0xFFC79060) : _wood,
      );
    }
  }

  @override
  bool shouldRepaint(_WeatherPainter old) =>
      old.weather != weather || old.moment != moment || old.withSun != withSun;
}
