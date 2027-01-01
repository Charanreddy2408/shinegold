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

/// The field under a golden sky, alive: real clouds drift over, gusts run
/// through the crop in waves, and the light comes up behind [sun] and then over
/// the land towards us.
///
/// All meadows are one scene. A new page takes the picture over as it stands and
/// moves it into its own place, so going on looks like one shot. After some
/// minutes without a touch the wind drops, so a page left open costs nothing. A
/// touch on the field brings a new gust. With reduced motion it is a still
/// picture from the start.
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
  static final _scene = _Scene();

  /// In this time the form of a new page has come up from the foot of the
  /// screen, on a slow phone too. Until then the land goes all the way down.
  static const _arrives = 1.3;

  late final Ticker _ticker;
  final _pictures = ScenePictures.instance;
  ui.FragmentShader? _shader;
  bool _still = false;

  /// For how long this page has been moving, in seconds.
  double _age = 0;
  Duration _ticked = Duration.zero;

  bool get _moves =>
      !_still &&
      _shader != null &&
      _pictures.field != null &&
      _pictures.clouds != null &&
      _pictures.wind != null;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _pictures.addListener(_arrived);
    _shader = _pictures.program?.fragmentShader();
  }

  void _arrived() {
    setState(() => _shader ??= _pictures.program?.fragmentShader());
    _wake();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = AppMotion.reduced(context);
    if (_still) _ticker.stop();
    if (ModalRoute.isCurrentOf(context) ?? true) {
      // A page that was only covered comes back in its own place.
      _scene.follow(this, glide: _moves && _age == 0);
      _wake();
    }
  }

  @override
  void didUpdateWidget(Meadow old) {
    super.didUpdateWidget(old);
    if (old.calm == widget.calm) return;
    _scene.stir();
    _wake();
  }

  void _gust() {
    _scene.gust();
    _wake();
  }

  void _wake() {
    if (_ticker.isActive || !_moves || _scene.lead != this) return;
    _ticked = Duration.zero;
    _ticker.start();
  }

  void _tick(Duration elapsed) {
    final step =
        (elapsed - _ticked).inMicroseconds / Duration.microsecondsPerSecond;
    _ticked = elapsed;
    _age += step;
    final leads = _scene.lead == this;
    final moving = leads && _scene.advance(step, calm: widget.calm);
    if (!moving && (!leads || _age >= _arrives)) _ticker.stop();
  }

  @override
  void dispose() {
    _pictures.removeListener(_arrived);
    _scene.leave(this);
    _ticker.dispose();
    _shader?.dispose();
    super.dispose();
  }

  /// Where this page wants everything to stand, when it is of [size].
  _Shot _frame(Size size) {
    final up = widget.risen.value.clamp(0.0, 1.0);
    final stage = widget.stage;
    final double high, top;
    if (stage != null) {
      // By the width alone. A form that grows covers more of the land, and the
      // land behind it stays as it is.
      high = size.width * 1.12 / ScenePictures.shape;
      top = stage.hills - high * (ScenePictures.ridge - 0.02);
    } else {
      final start = size.height * widget.horizon;
      high = math.max(
        size.width * 1.05 / ScenePictures.shape,
        (size.height - start) / (1 - ScenePictures.crop) * 1.02,
      );
      top = start - high * ScenePictures.crop;
    }
    // While the sun rises the eye moves in a little, the near land more than
    // the sky.
    final closer = 1 + 0.07 * (1 - up);
    final wide = high * ScenePictures.shape;
    // The track through the crop leads in from the left.
    final left = (size.width - wide) * 0.28;
    final land = Rect.fromLTWH(
      size.width / 2 + (left - size.width / 2) * closer,
      top + high * 0.02 * (1 - up),
      wide * closer,
      high * closer,
    );
    // The sun starts behind the hills and comes up behind the logo.
    final rest = stage?.sun ?? widget.sun.alongSize(size);
    final low = land.top + land.height * 0.16;
    return _Shot(
      width: size.width,
      land: land,
      // A strip of land is mostly crop: it stands up in front of the plain.
      lift: stage == null ? 0 : 0.07,
      sun: Offset(rest.dx, rest.dy + (low - rest.dy) * (1 - up)),
      up: up,
    );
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
                    painter: _MeadowPainter(this, widget, _shader),
                  ),
                ),
              ),
              if (widget.child != null) widget.child!,
            ],
          ),
        ),
      );
}

/// What is in the picture: where the land lies, how far the crop stands up in
/// front of the plain, and where the sun is and how far it is up.
class _Shot {
  const _Shot({
    required this.width,
    required this.land,
    required this.lift,
    required this.sun,
    required this.up,
  });

  /// Of the page.
  final double width;
  final Rect land;
  final double lift;
  final Offset sun;
  final double up;

  /// The part [done] of the way from here to [to].
  _Shot towards(_Shot to, double done) => _Shot(
        width: to.width,
        land: Rect.lerp(land, to.land, done)!,
        lift: ui.lerpDouble(lift, to.lift, done)!,
        sun: Offset.lerp(sun, to.sun, done)!,
        up: ui.lerpDouble(up, to.up, done)!,
      );
}

/// The one wind and the one camera of all meadows. The page on top leads, the
/// one it takes over from shows the same until it is gone.
class _Scene extends ChangeNotifier {
  /// A new page moves the picture into its place in the time and along the
  /// curve in which the logo flies there. So the sun stays behind the logo, and
  /// all of it is one move of the camera.
  static final _glides =
      AppMotion.reveal.inMicroseconds / Duration.microsecondsPerSecond;
  static const _path = Curves.fastOutSlowIn;

  /// So long it blows after the last touch, and so long it takes to drop.
  static const _blows = 180.0;
  static const _drops = 8.0;

  _MeadowState? lead;
  _Shot? _seen, _from;
  double _way = 1;

  /// How far the wind has come, in seconds of full wind. Clouds, waves and
  /// pollen all go by it.
  double blown = 40;

  /// Nothing at 0, a good breeze at 1.
  double wind = 0;
  double _speed = 0;
  double _extra = 0;
  double _idle = 0;

  void follow(_MeadowState page, {required bool glide}) {
    if (page == lead) return;
    _from = glide && lead != null ? _seen : null;
    _way = _from == null ? 1 : 0;
    lead = page;
    stir();
  }

  void leave(_MeadowState page) {
    if (page == lead) lead = null;
  }

  /// Somebody is there.
  void stir() => _idle = 0;

  void gust() {
    stir();
    _extra = math.min(_extra + 0.35, 0.45);
  }

  /// What a [page] of [size] shows now.
  _Shot shot(_MeadowState page, Size size) {
    final from = _from, lead = this.lead;
    final glides = _way < 1 && lead != null && from?.width == size.width;
    final shot = glides
        ? from!.towards(lead._frame(size), _path.transform(_way))
        : page._frame(size);
    if (page == lead) _seen = shot;
    return shot;
  }

  /// Goes on by [step] seconds. False when everything has come to rest.
  bool advance(double step, {required bool calm}) {
    _way = math.min(_way + step / _glides, 1);
    // A frame that comes late must not throw the crop about.
    final t = math.min(step, 0.05);
    _idle += t;
    _extra *= math.exp(-t / 2.5);
    final ends = ((_idle - _blows) / _drops).clamp(0.0, 1.0);
    // It swells and falls.
    final breath =
        0.78 + 0.15 * math.sin(blown * 0.55) + 0.09 * math.sin(blown * 0.33);
    final to = calm
        ? 0.0
        : math.min(breath + _extra, 1.2) *
            (1 - Curves.easeInOut.transform(ends));
    // The wind follows like a spring that never swings past: it takes a while
    // to rise, a touch or somebody typing is quicker.
    final pull = calm ? 7.0 : 2.5 + 8 * _extra;
    final off = wind - to, pace = _speed + pull * off;
    final fades = math.exp(-pull * t);
    wind = math.max(0, to + (off + pace * t) * fades);
    _speed = (_speed - pull * pace * t) * fades;
    if (to == 0 && wind < 0.02) wind = _speed = 0;
    blown += t * wind;
    notifyListeners();
    return _way < 1 || to > 0 || wind > 0;
  }
}

class _MeadowPainter extends CustomPainter {
  _MeadowPainter(this.page, this.meadow, this.shader)
      : super(
          repaint: Listenable.merge([scene, meadow.risen, meadow.stage]),
        );

  final _MeadowState page;
  final Meadow meadow;
  final ui.FragmentShader? shader;

  static _Scene get scene => _MeadowState._scene;

  /// Always gold, whatever the clock says.
  static const _hour = SkyMoment.evening;

  /// A form with round corners and faces looking over its edge stands in front
  /// of the land. Behind it the land goes on for this much.
  static const _behind = 40.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final _Shot(:land, :lift, :sun, :up) = scene.shot(page, size);
    final reach = math.max(280.0, math.min(size.shortestSide, 700) * 0.9);
    final program = shader, pictures = page._pictures;
    final field = pictures.field, clouds = pictures.clouds;
    final noise = pictures.wind;
    if (program == null || field == null || clouds == null || noise == null) {
      paintSky(canvas, size, _hour, land.top);
      paintLight(canvas, sun, reach, _hour, 0.35 + 0.65 * up, disc: 0);
      if (field != null) {
        canvas.drawRect(
          Rect.fromLTRB(0, land.bottom - 1, size.width, size.height),
          Paint()..color = const Color(0xFF545A0B),
        );
      }
      pictures.paintLand(canvas, land, _hour);
      return;
    }
    final stage = meadow.stage;
    final arriving = page._moves && page._age < _MeadowState._arrives;
    final low = stage == null || arriving
        ? size.height
        : math.min(size.height, stage.foot + _behind);
    final t = scene.blown;
    var n = 0;
    void set(double value) => program.setFloat(n++, value);
    void setColor(Color c) => [c.r, c.g, c.b].forEach(set);
    [
      size.width, size.height, //
      land.left, land.top, land.width, land.height, lift,
      sun.dx, sun.dy, reach, up, page._still ? 0.0 : scene.wind,
      // Each runs round after a whole turn, so the numbers stay small enough
      // for a phone to be exact with them.
      (t / 260) % 1, (t / 420) % 1, (t / 46) % 1, (t / 190) % 1,
      (t * 2.6) % (2 * math.pi),
    ].forEach(set);
    _hour.colors.forEach(setColor);
    setColor(_hour.light);
    setColor(_hour.onLand);
    program
      ..setImageSampler(0, field, filterQuality: FilterQuality.medium)
      ..setImageSampler(1, clouds, filterQuality: FilterQuality.low)
      ..setImageSampler(2, noise, filterQuality: FilterQuality.low);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, low),
      Paint()..shader = program,
    );
    _pollen(canvas, size, low, up, t);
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

  /// Pollen floating in the light, out of focus, as far down as [low].
  void _pollen(Canvas canvas, Size size, double low, double up, double time) {
    if (up <= 0) return;
    final many = (size.width * size.height / 16000).clamp(8, 26).round();
    for (final speck in _specks.take(many)) {
      final wide = size.width + 60;
      final x = (speck.x * wide + time * speck.speed) % wide - 30;
      final rise = (speck.y - time * speck.speed / 1900) % 1;
      final y =
          rise * size.height + math.sin(time * speck.bob + speck.turn) * 9;
      if (y > low) continue;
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
      old.page != page || old.meadow != meadow || old.shader != shader;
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
