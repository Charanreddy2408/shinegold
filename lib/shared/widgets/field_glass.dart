import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'scene_pictures.dart';

/// A sheet of frosted glass standing in the field: its greens and golds shine
/// through, out of focus.
///
/// The blur is made once, from the field picture itself. So it costs a slow
/// phone nothing while the wind moves the real field above it.
class FieldGlass extends StatelessWidget {
  const FieldGlass({super.key, required this.radius, required this.child});

  /// Of the two corners on top.
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
          boxShadow: AppColors.barShadow,
        ),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _GlassPainter(SkyMoment.now, radius),
            child: RepaintBoundary(child: child),
          ),
        ),
      );
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(this.moment, this.radius)
      : super(repaint: ScenePictures.instance);

  final SkyMoment moment;
  final double radius;

  /// Never so thin that quiet text is hard to read on the crop.
  static const _veil = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x80FFFDF0), Color(0xBFFBFAEC), Color(0xF0F6F7EC)],
    stops: [0, 0.4, 1],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final pane = RRect.fromRectAndCorners(
      area,
      topLeft: Radius.circular(radius),
      topRight: Radius.circular(radius),
    );
    canvas
      ..save()
      ..clipRRect(pane);
    if (ScenePictures.instance.haze case final haze?) {
      paintImage(
        canvas: canvas,
        rect: area,
        image: haze,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
        colorFilter: ColorFilter.mode(moment.onLand, BlendMode.modulate),
      );
      canvas.drawRect(area, Paint()..shader = _veil.createShader(area));
    }
    canvas
      ..restore()
      // Light on the upper edge, gone half way down the corners.
      ..drawRRect(
        pane.deflate(0.75),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
          ).createShader(Rect.fromLTWH(0, 0, size.width, radius * 1.5)),
      );
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.moment != moment || old.radius != radius;
}
