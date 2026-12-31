import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import 'animated_loading.dart';

/// The field just before sunrise: rows of a crop running to the horizon, and
/// the logo's sun coming up behind them. Everything on it is white or gold.
class NightField extends StatelessWidget {
  const NightField({super.key, required this.child, this.horizon = 150});

  final Widget child;

  /// How far down the rows start, in pixels.
  final double horizon;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _FieldPainter(horizon)),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Text, icons and buttons for the night field.
class OnNight extends StatelessWidget {
  const OnNight({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.onNight(Theme.of(context));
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

/// Where a page's opening number and button will be, while they load.
class HeroSkeleton extends StatelessWidget {
  const HeroSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Opacity(
        opacity: 0.16,
        child: ShineShimmer(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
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

class _FieldPainter extends CustomPainter {
  const _FieldPainter(this.horizon);

  final double horizon;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas
      ..clipRect(all)
      ..drawRect(
        all,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.night, AppColors.nightMid, AppColors.nightLow],
            stops: [0, 0.45, 1],
          ).createShader(Rect.fromLTWH(0, 0, size.width, 420)),
      );

    // The sun, off the top right corner, with its light in thin rings.
    final sun = Offset(size.width - 34, -14);
    final glow = Rect.fromCircle(center: sun, radius: 250);
    canvas.drawRect(
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.sun.withValues(alpha: 0.50),
            AppColors.sunDeep.withValues(alpha: 0.17),
            AppColors.sunDeep.withValues(alpha: 0),
          ],
          stops: const [0, 0.4, 1],
        ).createShader(glow),
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(
        sun,
        70.0 + i * 44,
        ring..color = AppColors.sunLight.withValues(alpha: 0.22 - i * 0.04),
      );
    }

    // Crop rows, closing in on the horizon under the sun.
    final from = Offset(size.width * 0.72, horizon);
    final row = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.onNight.withValues(alpha: 0),
          AppColors.onNight.withValues(alpha: 0.09),
        ],
      ).createShader(Rect.fromLTWH(0, horizon, size.width, 260));
    for (var i = -9; i <= 7; i++) {
      final end = Offset(from.dx + i * 74 + i.sign * i * i * 9, horizon + 320);
      canvas.drawPath(
        Path()
          ..moveTo(from.dx + i * 7, from.dy)
          ..quadraticBezierTo(
            from.dx + i * 26,
            horizon + 110,
            end.dx,
            math.max(end.dy, horizon + 1),
          ),
        row,
      );
    }
  }

  @override
  bool shouldRepaint(_FieldPainter old) => old.horizon != horizon;
}
