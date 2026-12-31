import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import 'freeze.dart';
import 'sky_field.dart';

/// The field at sunrise, moving: light comes up behind [sun], seedlings stand
/// up out of the rows and leaves tumble past on the wind.
///
/// The wind drops after a while and everything holds still, so a page left open
/// costs nothing. A touch on the field brings a new gust. With reduced motion
/// it is a still picture from the start.
class Meadow extends StatefulWidget {
  const Meadow({
    super.key,
    required this.sun,
    this.horizon = 0.66,
    this.land,
    this.risen = kAlwaysCompleteAnimation,
    this.calm = false,
    this.child,
  });

  /// Where the light comes from, as a share of the size.
  final Alignment sun;

  /// How far down the land starts, as a share of the height.
  final double horizon;

  /// How much of the foot is land, hills included, whatever the height. Used
  /// instead of [horizon] where something stands right above the hills.
  final double? land;

  /// First light at 0, the sun up at 1.
  final Animation<double> risen;

  /// Holds the wind back, such as while somebody types.
  final bool calm;
  final Widget? child;

  @override
  State<Meadow> createState() => _MeadowState();
}

class _MeadowState extends State<Meadow> with SingleTickerProviderStateMixin {
  static const _blows = 9.0;
  static const _drops = 3.5;

  late final Ticker _ticker = createTicker(_tick);
  final _air = ValueNotifier<_Air>(const _Air(0, 0));

  /// When this gust began, on the clock every meadow shares. A leaf is in the
  /// same place on the next page, so moving on looks like one scene.
  double? _since;

  static double get _now =>
      SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds /
      Duration.microsecondsPerSecond;

  bool get _mayMove => !widget.calm && !AppMotion.reduced(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settle();
  }

  @override
  void didUpdateWidget(Meadow old) {
    super.didUpdateWidget(old);
    if (old.calm != widget.calm) _settle();
  }

  void _settle() {
    if (_mayMove) {
      if (_since == null) _gust();
    } else {
      _ticker.stop();
      _air.value = _Air(_air.value.time, 0);
    }
  }

  void _gust() {
    if (!_mayMove) return;
    // A second gust carries on from the first instead of starting over.
    final blowing = _air.value.wind;
    _since = _now - 0.7 * blowing;
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration _) {
    final now = _now;
    final age = now - _since!;
    final up = (age / 0.7).clamp(0.0, 1.0);
    final down = ((age - _blows) / _drops).clamp(0.0, 1.0);
    _air.value = _Air(now,
        Curves.easeOut.transform(up) * (1 - Curves.easeInOut.transform(down)));
    if (down == 1) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _air.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _gust(),
          child: Stack(
            children: [
              Positioned.fill(
                child: Freeze(
                  until: widget.risen,
                  child: _layer(moving: false),
                ),
              ),
              Positioned.fill(
                child: RepaintBoundary(child: _layer(moving: true)),
              ),
              if (widget.child != null) widget.child!,
            ],
          ),
        ),
      );

  Widget _layer({required bool moving}) => CustomPaint(
        size: Size.infinite,
        painter: _MeadowPainter(
          moving: moving,
          sun: widget.sun,
          horizon: widget.horizon,
          foot: widget.land,
          risen: widget.risen,
          air: _air,
          moment: SkyMoment.now,
        ),
      );
}

/// The time on the meadow's clock, and how hard the wind blows from 0 to 1.
@immutable
class _Air {
  const _Air(this.time, this.wind);

  final double time;
  final double wind;
}

class _MeadowPainter extends CustomPainter {
  _MeadowPainter({
    required this.moving,
    required this.sun,
    required this.horizon,
    required this.foot,
    required this.risen,
    required this.air,
    required this.moment,
  }) : super(repaint: moving ? Listenable.merge([risen, air]) : risen);

  /// The layer in the wind, or the land under it.
  final bool moving;
  final Alignment sun;
  final double horizon;
  final double? foot;
  final Animation<double> risen;
  final ValueNotifier<_Air> air;
  final SkyMoment moment;

  static final List<_Leaf> _leaves = () {
    final random = math.Random(7);
    return [for (var i = 0; i < 34; i++) _Leaf(random, i)]
      ..sort((a, b) => a.near.compareTo(b.near));
  }();
  @override
  void paint(Canvas canvas, Size size) {
    final up = risen.value.clamp(0.0, 1.0);
    final _Air(:time, :wind) = air.value;
    // The far hills reach up a tenth of the height.
    final land =
        foot == null ? size.height * horizon : size.height * 1.1 - foot!;
    canvas.clipRect(Offset.zero & size);
    if (moving) {
      _rings(canvas, size, land, up, time);
      _rows(canvas, size, land, up, time, wind);
      _flutter(canvas, size, up, time, wind);
      return;
    }
    paintSky(canvas, size, moment, land);
    if (moment == SkyMoment.night) {
      paintStars(canvas, Size(size.width, land * 0.8), 1);
    }
    _light(canvas, size, land, up);
    _hills(canvas, size, land, up);
    _soil(canvas, size, land);
    _rows(canvas, size, land, up, 0, 0);
  }

  /// It starts below the hills and comes up behind the logo.
  Offset _sunAt(Size size, double land, double up) {
    final rest = sun.alongSize(size);
    return Offset(rest.dx, rest.dy + (land + 80 - rest.dy) * (1 - up));
  }

  static double _reach(Size size) =>
      math.max(280, math.min(size.shortestSide, 700) * 0.9);

  void _light(Canvas canvas, Size size, double land, double up) {
    final at = _sunAt(size, land, up);
    final reach = _reach(size);
    paintLight(
      canvas,
      at,
      reach,
      moment,
      0.35 + 0.65 * up,
      disc: 0,
    );
    // A pale heart, so the logo stands clear of the beams.
    final heart = Rect.fromCircle(center: at, radius: reach * 0.5);
    canvas.drawRect(
      heart,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.95),
            Colors.white.withValues(alpha: 0.7),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(heart),
    );
  }

  /// Rings of light going out over the sky, as far as the hills.
  void _rings(Canvas canvas, Size size, double land, double up, double time) {
    final at = _sunAt(size, land, up);
    final reach = _reach(size);
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, size.width, land - size.height * 0.1));
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var i = 0; i < 3; i++) {
      final far = (i / 3 + time / 12) % 1;
      canvas.drawCircle(
        at,
        reach * (0.38 + 0.6 * far),
        ring
          ..color = Colors.white
              .withValues(alpha: 0.7 * up * (1 - far) * math.min(1, far * 6)),
      );
    }
    canvas.restore();
  }

  void _hills(Canvas canvas, Size size, double land, double up) {
    void hill(double lift, double phase, double lower, Color color) =>
        canvas.drawPath(
          hillPath(
            size,
            top: land - lift + lower * (1 - up),
            lift: lift,
            phase: phase,
          ),
          Paint()..color = color,
        );
    hill(size.height * 0.10, 0.4, 40, const Color(0xFFD3EFBE));
    hill(size.height * 0.066, 2.2, 26, AppColors.hillFar);
    hill(size.height * 0.032, 4.0, 14, AppColors.hillNear);
  }

  /// Furrows meeting under the sun.
  void _soil(Canvas canvas, Size size, double land) {
    final deep = size.height - land;
    if (deep <= 0) return;
    final ground = Rect.fromLTWH(0, land, size.width, deep);
    canvas.drawRect(
      ground,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.hillNear,
            const Color(0xFF52B866),
          ],
        ).createShader(ground),
    );

    final middle = sun.alongSize(size).dx;
    final gap = _gap(size);
    final across = (size.width / gap).ceil() + 1;

    final furrows = Path();
    for (var r = -across * 5; r <= across * 5; r++) {
      final x = middle + (r + 0.5) * gap;
      furrows
        ..moveTo(middle + (r + 0.5) * gap * 0.04, land)
        ..lineTo(x - gap * 0.10, size.height)
        ..lineTo(x + gap * 0.10, size.height)
        ..close();
    }
    canvas.drawPath(
      furrows,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.leaf.withValues(alpha: 0.05),
            AppColors.leaf.withValues(alpha: 0.22),
          ],
        ).createShader(ground),
    );
  }

  static double _gap(Size size) =>
      math.max(62, math.min(size.width, 1400) * 0.17);

  /// The crop, a seedling every step along the furrows. The far rows stand
  /// still: at that size nobody sees them move.
  void _rows(
    Canvas canvas,
    Size size,
    double land,
    double up,
    double time,
    double wind,
  ) {
    final deep = size.height - land;
    if (deep <= 0) return;
    final middle = sun.alongSize(size).dx;
    final gap = _gap(size);
    const swaying = 4;
    for (var k = moving ? swaying : 9; k >= (moving ? 0 : swaying + 1); k--) {
      final close = 1 / (1 + 0.42 * k);
      final y = land + deep * (close * close * 0.94 + 0.04);
      final near = (y - land) / deep;
      // Near rows wait for the light to reach them.
      final grown = Curves.easeOutBack
          .transform(((up - 0.25 - 0.3 * near) / 0.45).clamp(0.0, 1.0));
      if (grown <= 0) continue;
      final tall = (10 + 30 * near) * grown;
      final paint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(1, tall * 0.06)
        ..color = Color.lerp(
          const Color(0xFF5BBB62),
          const Color(0xFF0F7A3E),
          near,
        )!;
      final reach = math.min(
        28,
        (size.width / (gap * math.max(near, 0.05)) / 2).ceil() + 1,
      );
      for (var r = -reach; r <= reach; r++) {
        final x = middle + r * gap * (0.04 + near * 0.96);
        if (x < -30 || x > size.width + 30) continue;
        final lean = wind *
            (0.20 * math.sin(time * 1.7 - x * 0.013 + k * 0.5) +
                0.07 * math.sin(time * 4.3 + r * 1.9 + k));
        _seedling(canvas, paint, Offset(x, y), tall, lean);
      }
    }
  }

  /// A stem with two leaves, bending over by [lean]. Small simple shapes, which
  /// a phone draws much faster than one large path.
  static void _seedling(
    Canvas canvas,
    Paint paint,
    Offset root,
    double tall,
    double lean,
  ) {
    final top = root + Offset(lean * tall, -tall * 0.62);
    canvas.drawLine(root, top, paint);
    for (final side in const [-1.0, 1.0]) {
      final long = tall * (side < 0 ? 0.26 : 0.3);
      canvas
        ..save()
        ..translate(top.dx, top.dy)
        ..rotate(-math.pi / 2 + side * 0.82 + lean * 1.4)
        ..scale(long)
        ..translate(1, 0)
        ..drawPath(_whole, paint)
        ..restore();
    }
  }

  static final Path _whole = Path()
    ..moveTo(-1, 0)
    ..cubicTo(-0.5, -0.62, 0.4, -0.52, 1, 0)
    ..cubicTo(0.4, 0.52, -0.5, 0.62, -1, 0)
    ..close();
  static final Path _half = Path()
    ..moveTo(-1, 0)
    ..cubicTo(-0.5, -0.62, 0.4, -0.52, 1, 0)
    ..quadraticBezierTo(0, 0.07, -1, 0)
    ..close();

  /// Leaves on the wind, each turning over as it goes.
  void _flutter(Canvas canvas, Size size, double up, double time, double wind) {
    final there = wind * up;
    if (there <= 0) return;
    // A phone needs fewer than a wide screen to look as full.
    final many = (size.width * size.height / 14000).clamp(10, 34).round();
    for (final leaf in _leaves.take(many)) {
      final wide = size.width + 120;
      final x = (leaf.x * wide + time * leaf.speed) % wide - 60;
      final y = leaf.y * size.height +
          math.sin(time * leaf.bob + leaf.turn) * (14 + 22 * leaf.near) +
          (x / wide) * 40;
      // Fades in and out at the edges, never popping up.
      final edge = math.min(1, math.min(x + 60, wide - 60 - x) / 80);
      if (edge <= 0) continue;
      final flip = math.cos(time * leaf.spin + leaf.turn);
      final long = 6 + 13 * leaf.near * leaf.near;
      final alpha = there * edge * (0.55 + 0.45 * leaf.near);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(leaf.turn + math.sin(time * leaf.bob * 1.3 + leaf.turn) * 0.9)
        ..scale(long, long * (0.14 + 0.86 * flip.abs()))
        ..drawPath(
          _whole,
          Paint()
            ..color =
                (flip > 0 ? leaf.color : leaf.under).withValues(alpha: alpha),
        )
        ..drawPath(
          _half,
          Paint()..color = Colors.white.withValues(alpha: alpha * 0.3),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_MeadowPainter old) =>
      old.sun != sun ||
      old.horizon != horizon ||
      old.foot != foot ||
      old.risen != risen ||
      old.air != air ||
      old.moment != moment;
}

class _Leaf {
  _Leaf(math.Random random, int i)
      : x = random.nextDouble(),
        y = 0.06 + random.nextDouble() * 0.8,
        near = random.nextDouble(),
        speed = 26 + random.nextDouble() * 34,
        bob = 0.8 + random.nextDouble() * 0.9,
        spin = 1.3 + random.nextDouble() * 2.2,
        turn = random.nextDouble() * math.pi * 2,
        color = _colors[i % 3].$1,
        under = _colors[i % 3].$2;

  static const _colors = [
    (AppColors.sun, AppColors.sunDeep),
    (Color(0xFF8CCB3A), Color(0xFF4FA63F)),
    (Color(0xFF2FA657), Color(0xFF0F7A3E)),
  ];

  final double x, y, near, speed, bob, spin, turn;
  final Color color, under;
}
