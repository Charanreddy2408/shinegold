import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import 'animated_loading.dart';
import 'scene_pictures.dart';

/// The sky behind every header, in the logo's greens and golds and in the light
/// of the hour: fresh green by day, gold in the evening, soft green at night.
/// Dark text reads on all of them.
class SkyField extends StatelessWidget {
  const SkyField({super.key, required this.child, this.moment});

  final Widget child;

  /// The clock's own when left out.
  final SkyMoment? moment;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _SkyPainter(moment ?? SkyMoment.now),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Text, icons and buttons for the sky.
class OnSky extends StatelessWidget {
  const OnSky({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.onSky(Theme.of(context));
    return Theme(
      data: theme,
      child: IconTheme.merge(
        data: theme.iconTheme,
        child: DefaultTextStyle.merge(
          style: theme.textTheme.bodyLarge,
          child: child,
        ),
      ),
    );
  }
}

/// Hills under [child], never behind its words, running on behind the round corners of
/// the page that starts there.
class OverHills extends StatelessWidget {
  const OverHills({
    super.key,
    required this.child,
    this.height = 40,
    this.behind = 0,
  });

  final Widget child;

  /// How far up the hills reach below [child].
  final double height;

  /// How much further they rise behind [child]. Only for a child on glass.
  final double behind;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: -AppSpacing.radiusXl,
            height: height + behind + AppSpacing.radiusXl,
            child: RepaintBoundary(
              child: CustomPaint(painter: _HillPainter()),
            ),
          ),
          Padding(padding: EdgeInsets.only(bottom: height), child: child),
        ],
      );
}

/// Where a page's opening number and button will be, while they load.
class HeroSkeleton extends StatelessWidget {
  const HeroSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Opacity(
        opacity: 0.55,
        child: ShineShimmer(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            child: Column(
              spacing: AppSpacing.xl,
              children: [
                SkeletonBone(height: 124, radius: AppSpacing.radiusLg),
                SkeletonBone(
                  height: AppSpacing.buttonHeight,
                  radius: AppSpacing.radiusMd,
                ),
              ],
            ),
          ),
        ),
      );
}

/// The sky, its sun or moon in the top right corner, and light around it.
class _SkyPainter extends CustomPainter {
  _SkyPainter(this.moment) : super(repaint: ScenePictures.instance);

  final SkyMoment moment;

  @override
  void paint(Canvas canvas, Size size) {
    paintSky(canvas, size, moment, math.min(size.height, 460));
    _clouds(canvas, size);
    final sun = Offset(size.width - 30, -6);
    paintLight(canvas, sun, 240, moment, 1, disc: 0, beams: false);
    if (moment == SkyMoment.night) {
      paintStars(canvas, Size(size.width, 220), 1);
    }
  }

  /// The same clouds as on the way in, standing still and thin enough for the
  /// words in front of them.
  void _clouds(Canvas canvas, Size size) {
    final clouds = ScenePictures.instance.clouds;
    if (clouds == null) return;
    final wide = math.max(560.0, math.min(size.width, 900) * 1.3);
    final area =
        Rect.fromLTWH(size.width * 0.42 - wide * 0.5, -34, wide, wide / 2);
    canvas.drawImageRect(
      clouds,
      Offset.zero & Size(clouds.width.toDouble(), clouds.height.toDouble()),
      area,
      Paint()
        ..filterQuality = FilterQuality.medium
        // The thickness is in the green channel: white that thick.
        ..colorFilter = const ColorFilter.matrix([
          0, 0, 0, 0, 255, //
          0, 0, 0, 0, 255,
          0, 0, 0, 0, 242,
          0, 0.62, 0, 0, 0,
        ]),
    );
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.moment != moment;
}

/// The colours of [moment] from the top down to [low].
void paintSky(Canvas canvas, Size size, SkyMoment moment, double low) =>
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: moment.colors,
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromLTWH(0, 0, size.width, math.max(1, low))),
    );

/// Warm light around the sun at [at], its beams turned by [turn], and the sun
/// itself.
void paintLight(
  Canvas canvas,
  Offset at,
  double reach,
  SkyMoment moment,
  double strength, {
  double turn = 0,
  double disc = 30,
  bool beams = true,
}) {
  final area = Rect.fromCircle(center: at, radius: reach);
  final warm = moment.light;
  Shader fade(double inner, double middle) => RadialGradient(
        colors: [
          warm.withValues(alpha: inner * strength),
          warm.withValues(alpha: middle * strength),
          warm.withValues(alpha: 0),
        ],
        stops: const [0, 0.42, 1],
      ).createShader(area);
  canvas.drawRect(area, Paint()..shader = fade(0.85, 0.28));

  if (beams) {
    canvas.drawPath(
      _beams(at, reach, turn),
      Paint()..shader = fade(0.55, 0.26),
    );
  }

  if (disc > 0) {
    canvas.drawCircle(
      at,
      disc,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Color.lerp(warm, Colors.white, 0.65)!,
            warm,
          ],
        ).createShader(Rect.fromCircle(center: at, radius: disc)),
    );
  }
}

Path _beams(Offset at, double reach, double turn) {
  final beams = Path();
  for (var i = 0; i < 12; i++) {
    final a = i * math.pi / 6 + turn;
    final half = 0.06 + 0.035 * math.sin(i * 2.4);
    beams
      ..moveTo(at.dx, at.dy)
      ..lineTo(
        at.dx + math.cos(a - half) * reach,
        at.dy + math.sin(a - half) * reach,
      )
      ..lineTo(
        at.dx + math.cos(a + half) * reach,
        at.dy + math.sin(a + half) * reach,
      )
      ..close();
  }
  return beams;
}

final List<(double, double, double)> _stars = () {
  final random = math.Random(3);
  return [
    for (var i = 0; i < 30; i++)
      (random.nextDouble(), random.nextDouble(), random.nextDouble()),
  ];
}();

void paintStars(Canvas canvas, Size size, double strength) {
  final star = Paint();
  for (final (x, y, s) in _stars) {
    canvas.drawCircle(
      Offset(x * size.width, y * size.height),
      0.8 + s * 1.2,
      star..color = Colors.white.withValues(alpha: (0.5 + s * 0.5) * strength),
    );
  }
}

class _HillPainter extends CustomPainter {
  _HillPainter() : super(repaint: ScenePictures.instance);

  @override
  void paint(Canvas canvas, Size size) {
    final pictures = ScenePictures.instance;
    if (pictures.field == null) {
      canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.4, size.width, size.height * 0.6),
        Paint()..color = AppColors.hillNear,
      );
      return;
    }
    canvas.clipRect(Offset.zero & size);
    final high = math.max(
      size.width * 1.12 / ScenePictures.shape,
      size.height * 1.02,
    );
    final wide = high * ScenePictures.shape;
    pictures.paintLand(
      canvas,
      Rect.fromLTWH(
        (size.width - wide) * 0.28,
        -high * 0.03,
        wide,
        high,
      ),
      SkyMoment.now,
    );
  }

  @override
  bool shouldRepaint(_HillPainter old) => false;
}
