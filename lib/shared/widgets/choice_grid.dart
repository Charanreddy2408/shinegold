import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import 'choice_row.dart';

/// The answers to one question in columns of the same width: all in one line
/// when the longest fits, otherwise two by two, otherwise under each other. No
/// answer is ever left alone at the start of a new line because of its length.
class ChoiceGrid<T> extends StatelessWidget {
  const ChoiceGrid({
    super.key,
    required this.values,
    required this.selected,
    required this.nameOf,
    required this.onSelected,
  });

  final List<T> values;
  final T? selected;
  final String Function(T value) nameOf;
  final ValueChanged<T> onSelected;

  static const double _gap = AppSpacing.sm;

  /// Inside one answer, left and right of its words.
  static const double _sides = AppSpacing.sm;

  double _longest(BuildContext context) {
    final style =
        Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 14);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var longest = 0.0;
    for (final value in values) {
      painter
        ..text = TextSpan(text: nameOf(value), style: style)
        ..layout();
      longest = math.max(longest, painter.width);
    }
    painter.dispose();
    return longest + 2 * _sides + 4;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final each = math.max(48, _longest(context));
          bool fits(int n) => n * each + (n - 1) * _gap <= box.maxWidth;
          final n = values.length;
          // Three across only for three: otherwise one is left over.
          final columns = [n, if (n > 5) 5, if (n > 4) 4, 2]
              .firstWhere((c) => c <= n && fits(c), orElse: () => 1);
          return Column(
            spacing: _gap,
            children: [
              for (var i = 0; i < n; i += columns)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: _gap,
                    children: [
                      for (var j = i; j < i + columns; j++)
                        Expanded(
                          child: j >= n
                              ? const SizedBox.shrink()
                              : ShineChoice(
                                  label: nameOf(values[j]),
                                  sides: _sides,
                                  selected: values[j] == selected,
                                  onTap: () => onSelected(values[j]),
                                ),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      );
}
