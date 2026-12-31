import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';

/// How a count changed over time, as a green line on the sky. Touch or
/// slide along it to read any point.
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.values,
    required this.labels,
    required this.selected,
    required this.onSelected,
    required this.semanticLabel,
    this.height = 132,
  }) : assert(values.length == labels.length, 'One label for each value');

  final List<double> values;

  /// Under the line. As many are drawn as fit, always with the last.
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  /// The line in words, for a screen reader.
  final String semanticLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall!.copyWith(
          fontSize: 12,
          color: AppColors.onSkySoft,
        );
    return Semantics(
      label: semanticLabel,
      image: true,
      child: LayoutBuilder(
        builder: (context, box) {
          void pick(Offset at) {
            final step = (box.maxWidth - _TrendPainter.edge * 2) /
                math.max(1, values.length - 1);
            final i = ((at.dx - _TrendPainter.edge) / step)
                .round()
                .clamp(0, values.length - 1);
            if (i == selected) return;
            HapticFeedback.selectionClick();
            onSelected(i);
          }

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => pick(d.localPosition),
            onHorizontalDragStart: (d) => pick(d.localPosition),
            onHorizontalDragUpdate: (d) => pick(d.localPosition),
            child: TweenAnimationBuilder<_Line>(
              tween: _LineTween(begin: const _Line([]), end: _Line(values)),
              duration:
                  AppMotion.reduced(context) ? Duration.zero : AppMotion.reveal,
              curve: AppMotion.easeOut,
              builder: (context, line, _) => RepaintBoundary(
                child: CustomPaint(
                  size: Size(box.maxWidth, height),
                  painter: _TrendPainter(
                    values: line.values,
                    labels: labels,
                    selected: selected,
                    style: style,
                    scaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.3),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The heights of the line, so a change of numbers bends it instead of
/// swapping it.
class _Line {
  const _Line(this.values);

  final List<double> values;

  @override
  bool operator ==(Object other) =>
      other is _Line && listEquals(other.values, values);

  @override
  int get hashCode => Object.hashAll(values);
}

class _LineTween extends Tween<_Line> {
  _LineTween({super.begin, super.end});

  @override
  _Line lerp(double t) {
    final to = end!.values;
    final from = begin?.values;
    return _Line([
      for (var i = 0; i < to.length; i++)
        // The first time it grows up from the ground.
        ((from != null && i < from.length ? from[i] : 0) * (1 - t)) + to[i] * t,
    ]);
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.values,
    required this.labels,
    required this.selected,
    required this.style,
    required this.scaler,
  });

  /// Room for half a dot, and half a label, at each end.
  static const edge = 14.0;
  static const _top = 14.0;

  final List<double> values;
  final List<String> labels;
  final int selected;
  final TextStyle style;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final words = [
      for (final label in labels)
        TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
          maxLines: 1,
        )..layout(),
    ];
    final wordHeight = words.fold(0.0, (h, w) => math.max(h, w.height));
    final ground = size.height - wordHeight - AppSpacing.sm;
    final most = math.max(1.0, values.reduce(math.max));
    final step = (size.width - edge * 2) / math.max(1, values.length - 1);
    final points = [
      for (final (i, v) in values.indexed)
        Offset(
          values.length == 1 ? size.width / 2 : edge + step * i,
          ground - (ground - _top) * v / most,
        ),
    ];

    final grid = Paint()
      ..strokeWidth = 1
      ..color = AppColors.leaf.withValues(alpha: 0.14);
    for (final share in const [0.0, 0.5, 1.0]) {
      final y = _top + (ground - _top) * share;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final line = _smooth(points);
    canvas
      ..drawPath(
        Path.from(line)
          ..lineTo(points.last.dx, ground)
          ..lineTo(points.first.dx, ground)
          ..close(),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.chart1.withValues(alpha: 0.34),
              AppColors.chart1.withValues(alpha: 0.02),
            ],
          ).createShader(Rect.fromLTRB(0, _top, size.width, ground)),
      )
      // A wide faint line under the real one, as light around it.
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.55),
      )
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.chart1,
      );

    final at = points[selected.clamp(0, points.length - 1)];
    canvas
      ..drawLine(
        at,
        Offset(at.dx, ground),
        Paint()
          ..strokeWidth = 1.5
          ..color = AppColors.chart1.withValues(alpha: 0.5),
      )
      ..drawCircle(
          at, 11, Paint()..color = AppColors.sun.withValues(alpha: 0.45))
      ..drawCircle(at, 7.5, Paint()..color = AppColors.leaf)
      ..drawCircle(at, 5, Paint()..color = AppColors.sun);

    // The chosen label first, then the rest where there is room.
    final taken = <Rect>[];
    final order = [
      selected.clamp(0, words.length - 1),
      words.length - 1,
      0,
      for (var i = 0; i < words.length; i++) i,
    ];
    for (final i in order) {
      final word = words[i];
      final left = (points[i].dx - word.width / 2)
          .clamp(0.0, math.max(0.0, size.width - word.width))
          .toDouble();
      final rect = Rect.fromLTWH(
        left,
        size.height - wordHeight,
        word.width,
        word.height,
      );
      if (taken.any((t) => t.inflate(6).overlaps(rect))) continue;
      taken.add(rect);
      if (i == selected) {
        word
          ..text = TextSpan(
            text: labels[i],
            style: style.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
            ),
          )
          ..layout();
      }
      word.paint(canvas, rect.topLeft);
    }
    for (final word in words) {
      word.dispose();
    }
  }

  /// Rounds the corners without ever rising above, or falling below, the
  /// counts themselves.
  static Path _smooth(List<Offset> p) {
    final path = Path()..moveTo(p.first.dx, p.first.dy);
    if (p.length < 2) return path;
    final slopes = [
      for (var i = 0; i < p.length - 1; i++)
        (p[i + 1].dy - p[i].dy) / (p[i + 1].dx - p[i].dx),
    ];
    double tangent(int i) {
      if (i == 0) return slopes.first;
      if (i == p.length - 1) return slopes.last;
      final (a, b) = (slopes[i - 1], slopes[i]);
      return a * b <= 0 ? 0 : 2 * a * b / (a + b);
    }

    for (var i = 0; i < p.length - 1; i++) {
      final third = (p[i + 1].dx - p[i].dx) / 3;
      path.cubicTo(
        p[i].dx + third,
        p[i].dy + tangent(i) * third,
        p[i + 1].dx - third,
        p[i + 1].dy - tangent(i + 1) * third,
        p[i + 1].dx,
        p[i + 1].dy,
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.values != values ||
      old.selected != selected ||
      old.labels != labels ||
      old.style != style ||
      old.scaler != scaler;
}
