import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/utils/l10n_ext.dart';

/// "Welcome" in hand-drawn letters, written from left to right as the page
/// opens, and again in the other script when the language changes.
///
/// It is a drawing rather than text: it takes the size of its place, up to
/// [height].
class WelcomeWord extends StatelessWidget {
  const WelcomeWord({super.key});

  static const double height = 78;

  @override
  Widget build(BuildContext context) {
    final word = context.l10n.welcome;
    final letters = Padding(
      // The mask stops at the edge, and some letters reach past their line:
      // Telugu and Kannada hang a letter under the word.
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Text(
        word,
        maxLines: 1,
        textScaler: TextScaler.noScaling,
        style: AppTypography.greeting.copyWith(fontSize: 56),
      ),
    );
    return Semantics(
      header: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Written(key: ValueKey(word), child: letters),
      ),
    );
  }
}

/// Letters that appear from left to right, as if a pen wrote them. Once, when
/// they are new.
class Written extends StatelessWidget {
  const Written({super.key, required this.child});

  final Widget child;

  /// How much of the word the tip of the pen is wide.
  static const _tip = 0.22;

  @override
  Widget build(BuildContext context) => AppMotion.reduced(context)
      ? child
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1100),
          curve: const Interval(0.2, 1, curve: Curves.easeInOutSine),
          child: child,
          builder: (context, written, child) => written == 1
              ? child!
              : ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (box) {
                    final pen = written * (1 + _tip);
                    return LinearGradient(
                      colors: const [Colors.white, Color(0x00FFFFFF)],
                      stops: [
                        (pen - _tip).clamp(0.0, 1.0),
                        pen.clamp(0.0, 1.0),
                      ],
                    ).createShader(box);
                  },
                  child: child,
                ),
        );
}
