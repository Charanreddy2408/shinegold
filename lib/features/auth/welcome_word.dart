import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/utils/l10n_ext.dart';

/// "Welcome" in hand-drawn letters, written from left to right as the page
/// opens, and again in the other script when the language changes.
class WelcomeWord extends StatelessWidget {
  const WelcomeWord({super.key, this.big = false});

  /// Under the big logo. Small beside it, on a small phone or while typing.
  final bool big;

  @override
  Widget build(BuildContext context) {
    final word = context.l10n.welcome;
    final letters = Padding(
      // The mask stops at the edge, and some letters reach past their line:
      // Telugu and Kannada hang a letter under the word.
      padding: EdgeInsets.fromLTRB(6, 0, 6, big ? 12 : 4),
      child: Text(
        word,
        maxLines: 1,
        textScaler: big ? TextScaler.noScaling : null,
        style: AppTypography.greeting.copyWith(fontSize: big ? 56 : 32),
      ),
    );
    return Semantics(
      header: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: big ? Alignment.center : AlignmentDirectional.centerStart,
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
