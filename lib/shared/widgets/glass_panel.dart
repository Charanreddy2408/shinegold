import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// A pane of frosted glass in front of the sky and the hills. What lies behind
/// it is blurred for real, so keep to one on a page.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.sm),
  });

  final Widget child;
  final EdgeInsets padding;

  static const radius = AppSpacing.radiusXl;

  /// The veil over what lies behind, thinner towards the foot. Never so thin
  /// that quiet text is hard to read on the hills.
  static const veil = [Color(0x99FFFFFF), Color(0x59FFFFFF)];

  /// Colours come through the frost a little stronger, as they do in glass.
  static final _frost = ui.ImageFilter.compose(
    outer: ui.ImageFilter.blur(
      sigmaX: 14,
      sigmaY: 14,
      tileMode: TileMode.mirror,
    ),
    inner: const ColorFilter.matrix([
      1.24, -0.21, -0.03, 0, 0, //
      -0.06, 1.09, -0.03, 0, 0,
      -0.06, -0.21, 1.27, 0, 0,
      0, 0, 0, 1, 0,
    ]),
  );

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: const _ShadowPainter(),
        foregroundPainter: const _RimPainter(radius),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: _frost,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: veil,
                ),
              ),
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      );
}

/// The light that catches the edge of a pane: bright at the top left, gone at
/// the sides, and back a little at the bottom right.
class GlassRim extends StatelessWidget {
  const GlassRim({super.key, required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _RimPainter(radius),
        child: child,
      );
}

class _RimPainter extends CustomPainter {
  const _RimPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(area, Radius.circular(radius)).deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFFFFF),
            Color(0x66FFFFFF),
            Color(0x4DFFFFFF),
            Color(0xCCFFFFFF),
          ],
          stops: [0, 0.35, 0.7, 1],
        ).createShader(area),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.radius != radius;
}

/// Around the pane only. Under it, the shadow would show through the glass.
class _ShadowPainter extends CustomPainter {
  const _ShadowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pane = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(GlassPanel.radius),
    );
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect((Offset.zero & size).inflate(60))
          ..addRRect(pane),
      )
      ..drawRRect(
        pane.shift(const Offset(0, 10)),
        Paint()
          ..color = AppColors.leafDeep.withValues(alpha: 0.2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) => false;
}
