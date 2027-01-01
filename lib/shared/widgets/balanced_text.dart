import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// A headline whose lines come out near the same length, so one word is never
/// left alone on the last line in any language. Kannada and Telugu words are
/// long: when one is wider than its place, the headline shrinks to hold it
/// instead of breaking the word.
class BalancedText extends StatelessWidget {
  const BalancedText(
    this.data, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
  });

  final String data;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return _Balance(
      centered: textAlign == TextAlign.center,
      child: Text(
        data,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
      ),
    );
  }
}

class _Balance extends SingleChildRenderObjectWidget {
  const _Balance({required this.centered, required super.child});

  final bool centered;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBalance(centered);

  @override
  void updateRenderObject(BuildContext context, _RenderBalance renderObject) =>
      renderObject.centered = centered;
}

class _RenderBalance extends RenderShiftedBox {
  _RenderBalance(this._centered) : super(null);

  bool _centered;
  set centered(bool value) {
    if (value == _centered) return;
    _centered = value;
    markNeedsLayout();
  }

  /// Below 1 when the longest word does not fit.
  double _scale = 1;

  static double _fit(RenderBox text, double width) {
    if (!width.isFinite || width <= 0) return 1;
    final word = text.getMinIntrinsicWidth(double.infinity);
    return word <= width ? 1 : math.max(0.6, width / (word + 1));
  }

  double _heightAt(double width) {
    final scale = _fit(child!, width);
    return child!.getMaxIntrinsicHeight(width / scale) * scale;
  }

  // The height of the shrunk headline, so a row of cards that asks for it
  // leaves no empty line below.
  @override
  double computeMinIntrinsicHeight(double width) => _heightAt(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightAt(width);

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final loose = constraints.loosen();
    final scale = _fit(child!, loose.maxWidth);
    final size = child!.getDryLayout(
      loose.copyWith(maxWidth: loose.maxWidth / scale),
    );
    return constraints.constrain(size * scale);
  }

  @override
  void performLayout() {
    final text = child!;
    _scale = _fit(text, constraints.maxWidth);
    final loose = constraints
        .loosen()
        .copyWith(maxWidth: constraints.maxWidth / _scale);

    double heightAt(double width) {
      text.layout(loose.copyWith(maxWidth: width), parentUsesSize: true);
      return text.size.height;
    }

    bool clipped() => text is RenderParagraph && text.didExceedMaxLines;

    final full = heightAt(loose.maxWidth);
    final oneLine = text.getMinIntrinsicHeight(double.infinity);
    if (loose.maxWidth.isFinite && full > oneLine + 0.5 && !clipped()) {
      // Find the narrowest width that keeps the same number of lines, but
      // never one that would break a word.
      var low = text.getMinIntrinsicWidth(double.infinity);
      var high = loose.maxWidth;
      while (high - low > 4) {
        final mid = (low + high) / 2;
        if (heightAt(mid) <= full && !clipped()) {
          high = mid;
        } else {
          low = mid;
        }
      }
      heightAt(high);
    }

    size = constraints.constrain(text.size * _scale);
    (text.parentData! as BoxParentData).offset =
        Offset(_centered ? (size.width - text.size.width * _scale) / 2 : 0, 0);
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void applyPaintTransform(RenderObject child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    if (_scale != 1) transform.multiply(_transform);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 1) return super.paint(context, offset);
    final at = offset + (child!.parentData! as BoxParentData).offset;
    layer = context.pushTransform(
      needsCompositing,
      at,
      _transform,
      (context, offset) => context.paintChild(child!, offset),
      oldLayer: layer as TransformLayer?,
    );
  }
}
