import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import 'springy.dart';

/// A figure whose digits roll to their new value, as on a counter, so the eye
/// catches what changed. Still the first time; anything but digits stays put.
class RollingNumber extends StatefulWidget {
  const RollingNumber(this.text, {super.key, this.style});

  /// Already written out: `₹12,450`.
  final String text;
  final TextStyle? style;

  @override
  State<RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<RollingNumber> {
  bool _changed = false;

  @override
  void didUpdateWidget(RollingNumber old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _changed = true;
  }

  @override
  Widget build(BuildContext context) {
    final letters = widget.text.characters.toList();
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          for (final (i, letter) in letters.indexed)
            // Counted from the right, so the ones stay the ones.
            switch (int.tryParse(letter)) {
              final digit? => _Digit(
                  key: ValueKey('digit ${letters.length - i}'),
                  digit,
                  style: widget.style,
                  rollIn: _changed,
                ),
              null => Text(letter, style: widget.style, maxLines: 1),
            },
        ],
      ),
    );
  }
}

class _Digit extends StatelessWidget {
  const _Digit(
    this.digit, {
    super.key,
    required this.style,
    required this.rollIn,
  });

  final int digit;
  final TextStyle? style;

  /// A digit the number did not have before.
  final bool rollIn;

  @override
  Widget build(BuildContext context) => Springy(
        to: digit.toDouble(),
        from: rollIn ? 0 : null,
        spring: AppSprings.swap,
        builder: (_, at, __) {
          final low = at.floor();
          final part = at - low;
          Text face(int n) => Text('${n % 10}', style: style, maxLines: 1);
          if (part == 0) return face(low);
          return ClipRect(
            child: Stack(
              children: [
                FractionalTranslation(
                  translation: Offset(0, -part),
                  child: face(low),
                ),
                FractionalTranslation(
                  translation: Offset(0, 1 - part),
                  child: face(low + 1),
                ),
              ],
            ),
          );
        },
      );
}
