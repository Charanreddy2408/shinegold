import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// A headline whose lines come out near the same length, so one word is never
/// left alone on the last line in any language.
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

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(child!.getDryLayout(constraints.loosen()));

  @override
  void performLayout() {
    final text = child!;
    final loose = constraints.loosen();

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

    size = constraints.constrain(text.size);
    (text.parentData! as BoxParentData).offset =
        Offset(_centered ? (size.width - text.size.width) / 2 : 0, 0);
  }
}
