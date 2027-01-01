import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import 'scene_pictures.dart';
import 'sky_field.dart';

/// Where the scene stands on a page whose form takes more or less room, such as
/// while somebody types. The page's layout sets it, the scene reads it when it
/// paints, so the hills never lag behind the form.
class MeadowStage extends ChangeNotifier {
  Offset _sun = Offset.zero;
  double _hills = 0, _foot = 0;

  /// The middle of the sun, in the meadow's own box.
  Offset get sun => _sun;

  /// How far down the hills begin.
  double get hills => _hills;

  /// How far down the land can be seen. Something stands in front of the rest,
  /// so it is not painted.
  double get foot => _foot;

  void place({
    required Offset sun,
    required double hills,
    required double foot,
  }) {
    if (sun == _sun && hills == _hills && foot == _foot) return;
    _sun = sun;
    _hills = hills;
    _foot = foot;
    notifyListeners();
  }
}

/// The field at sunrise, alive: real clouds drift over, the wind runs through
/// the crop in waves and the light comes up behind [sun] and then over the
/// land towards us.
///
/// The wind drops after a while and everything holds still, so a page left open
/// costs nothing. A touch on the field brings a new gust. With reduced motion
/// it is a still picture from the start.
class Meadow extends StatefulWidget {
  const Meadow({
    super.key,
    this.sun = Alignment.center,
    this.horizon = 0.66,
    this.stage,
    this.risen = kAlwaysCompleteAnimation,
    this.calm = false,
    this.child,
  });

  /// Where the light comes from, as a share of the size.
  final Alignment sun;

  /// How far down the land starts, as a share of the height.
  final double horizon;

  /// Instead of [sun] and [horizon], where the page's layout decides.
  final MeadowStage? stage;

  /// First light at 0, the sun up at 1.
  final Animation<double> risen;

  /// Holds the wind back, such as while somebody types.
  final bool calm;
  final Widget? child;

  @override
  State<Meadow> createState() => _MeadowState();
}

class _MeadowState extends State<Meadow> with SingleTickerProviderStateMixin {
  static const _blows = 24.0;
  static const _drops = 6.0;

  late final Ticker _ticker = createTicker(_tick);
  final _wind = ValueNotifier<double>(0);
  final _pictures = ScenePictures.instance;
  ui.FragmentShader? _shader;
  double? _since;

  /// How long the wind has blown, in seconds, for every meadow together. The
  /// next page shows the same clouds in the same place, so moving on looks
  /// like one scene.
  static double _blown = 40;
  static double _last = 0;

  static double get _now =>
      SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds /
      Duration.microsecondsPerSecond;

  bool get _mayMove => !widget.calm && !AppMotion.reduced(context);

  @override
  void initState() {
    super.initState();
    _pictures.addListener(_arrived);
    _shader = _pictures.program?.fragmentShader();
  }

  void _arrived() => setState(
        () => _shader ??= _pictures.program?.fragmentShader(),
      );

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
      // Held as it stands: nothing jumps while somebody types.
      _ticker.stop();
      _since = null;
    }
  }

  void _gust() {
    if (!_mayMove) return;
    // A second gust carries on from the first instead of starting over.
    _since = _now - 1.2 * _wind.value;
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration _) {
    final now = _now;
    final age = now - _since!;
    final up = (age / 1.2).clamp(0.0, 1.0);
    final down = ((age - _blows) / _drops).clamp(0.0, 1.0);
    final wind =
        Curves.easeInOut.transform(up) * (1 - Curves.easeInOut.transform(down));
    // Two meadows during a page change must not make it blow twice as fast.
    final step = (now - _last).clamp(0.0, 0.05);
    _last = now;
    _blown += step * wind;
    _wind.value = wind;
    _shaken.value = _blown;
    if (down == 1) _ticker.stop();
  }

  final _shaken = ValueNotifier<double>(_blown);

  @override
  void dispose() {
    _pictures.removeListener(_arrived);
    _ticker.dispose();
    _wind.dispose();
    _shaken.dispose();
    _shader?.dispose();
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
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _MeadowPainter(
                      shader: _shader,
                      pictures: _pictures,
                      sun: widget.sun,
                      horizon: widget.horizon,
                      stage: widget.stage,
                      risen: widget.risen,
                      blown: _shaken,
                      wind: _wind,
                      moment: SkyMoment.now,
                    ),
                  ),
                ),
              ),
              if (widget.child != null) widget.child!,
            ],
          ),
        ),
      );
}

class _MeadowPainter extends CustomPainter {
  _MeadowPainter({
    required this.shader,
    required this.pictures,
    required this.sun,
    required this.horizon,
    required this.stage,
    required this.risen,
    required this.blown,
    required this.wind,
    required this.moment,
  }) : super(repaint: Listenable.merge([risen, blown, stage]));

  final ui.FragmentShader? shader;
  final ScenePictures pictures;
  final Alignment sun;
  final double horizon;
  final MeadowStage? stage;
  final Animation<double> risen;
  final ValueNotifier<double> blown;
  final ValueNotifier<double> wind;
  final SkyMoment moment;

  /// Where the field picture lies. While the sun rises the eye moves in a
  /// little, the near land more than the sky.
  Rect _land(Size size, double up) {
    final double high, top;
    if (stage case final stage?) {
      high = math.max(
        size.width * 1.12 / ScenePictures.shape,
        (stage.foot - stage.hills) * 1.35,
      );
      top = stage.hills - high * (ScenePictures.ridge - 0.02);
    } else {
      final start = size.height * horizon;
      high = math.max(
        size.width * 1.05 / ScenePictures.shape,
        (size.height - start) / (1 - ScenePictures.crop) * 1.02,
      );
      top = start - high * ScenePictures.crop;
    }
    final closer = 1 + 0.07 * (1 - up);
    final wide = high * ScenePictures.shape;
    // The track through the crop leads in from the left.
    final left = (size.width - wide) * 0.28;
    return Rect.fromLTWH(
      size.width / 2 + (left - size.width / 2) * closer,
      top + high * 0.02 * (1 - up),
      wide * closer,
      high * closer,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final up = risen.value.clamp(0.0, 1.0);
    final land = _land(size, up);
    final rest = stage?.sun ?? sun.alongSize(size);
    // It starts behind the hills and comes up behind the logo.
    final at = Offset(
      rest.dx,
      rest.dy + (land.top + land.height * 0.16 - rest.dy) * (1 - up),
    );
    final reach = math.max(280.0, math.min(size.shortestSide, 700) * 0.9);
    final program = shader;
    final field = pictures.field, clouds = pictures.clouds;
    final noise = pictures.wind;
    if (program == null || field == null || clouds == null || noise == null) {
      paintSky(canvas, size, moment, land.top);
      paintLight(canvas, at, reach, moment, 0.35 + 0.65 * up, disc: 0);
      pictures.paintLand(canvas, land, moment);
      return;
    }
    final t = blown.value;
    var n = 0;
    void set(double value) => program.setFloat(n++, value);
    void setColor(Color c) => [c.r, c.g, c.b].forEach(set);
    [
      size.width, size.height, //
      land.left, land.top, land.width, land.height,
      at.dx, at.dy, reach, up, wind.value,
      // Each runs round after a whole turn, so the numbers stay small enough
      // for a phone to be exact with them.
      (t / 260) % 1, (t / 420) % 1, (t / 34) % 1, (t / 190) % 1,
      (t * 2.6) % (2 * math.pi),
    ].forEach(set);
    moment.colors.forEach(setColor);
    setColor(moment.light);
    setColor(moment.onLand);
    program
      ..setImageSampler(0, field, filterQuality: FilterQuality.medium)
      ..setImageSampler(1, clouds, filterQuality: FilterQuality.low)
      ..setImageSampler(2, noise, filterQuality: FilterQuality.low);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, stage?.foot ?? size.height),
      Paint()..shader = program,
    );
    _pollen(canvas, size, up, t);
  }

  static final List<_Speck> _specks = () {
    final random = math.Random(7);
    return [for (var i = 0; i < 26; i++) _Speck(random)];
  }();

  static final _spot = Paint()
    ..shader = const RadialGradient(
      colors: [Color(0xFFFFFDF0), Color(0xB3FFEFA8), Color(0x00FFE38A)],
      stops: [0, 0.35, 1],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));

  /// Pollen floating in the light, out of focus.
  void _pollen(Canvas canvas, Size size, double up, double time) {
    if (up <= 0) return;
    final many = (size.width * size.height / 16000).clamp(8, 26).round();
    for (final speck in _specks.take(many)) {
      final wide = size.width + 60;
      final x = (speck.x * wide + time * speck.speed) % wide - 30;
      final rise = (speck.y - time * speck.speed / 1900) % 1;
      final y =
          rise * size.height + math.sin(time * speck.bob + speck.turn) * 9;
      final twinkle = 0.55 + 0.45 * math.sin(time * speck.bob * 2 + speck.turn);
      final ends = math.min(1.0, math.min(rise, 1 - rise) * 8);
      canvas
        ..save()
        ..translate(x, y)
        ..scale(speck.size)
        ..drawCircle(
          Offset.zero,
          1,
          _spot
            ..color =
                Colors.white.withValues(alpha: 0.85 * up * ends * twinkle),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_MeadowPainter old) =>
      old.shader != shader ||
      old.sun != sun ||
      old.horizon != horizon ||
      old.stage != stage ||
      old.risen != risen ||
      old.blown != blown ||
      old.moment != moment;
}

class _Speck {
  _Speck(math.Random random)
      : x = random.nextDouble(),
        y = random.nextDouble(),
        size = 1.2 + 3.4 * math.pow(random.nextDouble(), 3),
        speed = 5 + random.nextDouble() * 11,
        bob = 0.4 + random.nextDouble() * 0.5,
        turn = random.nextDouble() * math.pi * 2;

  final double x, y, size, speed, bob, turn;
}
