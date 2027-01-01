import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../utils/land_shape.dart';
import 'shine_image.dart';
import 'corners.dart';

/// A farm's own picture: its real boundary, else its photo, else the first
/// letter of its name. The same mark flies from the list to the farm page.
class FarmMark extends StatelessWidget {
  const FarmMark({
    super.key,
    required this.farmId,
    required this.name,
    this.boundary = const [],
    this.photoUrl,
    this.size = 56,
    this.hero = true,
  });

  final String farmId;
  final String name;

  /// Corners as (latitude, longitude).
  final List<(double, double)> boundary;
  final String? photoUrl;
  final double size;
  final bool hero;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.identity(farmId);
    final mark = SizedBox.square(
      dimension: size,
      child: photoUrl != null && boundary.length < 3
          ? ShineImage(url: photoUrl!, width: size, height: size)
          : DecoratedBox(
              decoration: ShapeDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(color, Colors.white, 0.22)!, color],
                ),
                shape: AppTheme.shape(Corners.of(context, size * 0.28)),
              ),
              child: boundary.length >= 3
                  ? CustomPaint(painter: LandShapePainter(boundary))
                  : Center(
                      child: Text(
                        name.trim().isEmpty
                            ? '?'
                            : name.trim().characters.first.toUpperCase(),
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(color: Colors.white),
                      ),
                    ),
            ),
    );
    return ExcludeSemantics(
      child: hero ? Hero(tag: 'farm-mark-$farmId', child: mark) : mark,
    );
  }
}

/// Draws a boundary north-up, true to its proportions, inside the box.
class LandShapePainter extends CustomPainter {
  const LandShapePainter(this.boundary);

  final List<(double, double)> boundary;

  @override
  void paint(Canvas canvas, Size size) {
    if (boundary.length < 3) return;
    final path = landPath(boundary, size, size.shortestSide * 0.18);
    canvas
      ..drawPath(path, Paint()..color = Colors.white.withValues(alpha: 0.28))
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
  }

  @override
  bool shouldRepaint(LandShapePainter old) => old.boundary != boundary;
}
