import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';

/// Two icons that take turns in one place, such as play and pause. The old one
/// shrinks away while the new one grows out of the same point.
///
/// Give each [child] its own key. With reduced motion they only fade.
class IconSwap extends StatelessWidget {
  const IconSwap({super.key, required this.child});

  IconSwap.icon(IconData icon, {Key? key, double? size, Color? color})
      : this(
          key: key,
          child: Icon(icon, key: ValueKey(icon), size: size, color: color),
        );

  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: AppMotion.quick,
        reverseDuration: AppMotion.exit,
        switchInCurve: AppMotion.easeOut,
        switchOutCurve: AppMotion.easeOut.flipped,
        transitionBuilder: (child, shown) {
          final faded = FadeTransition(opacity: shown, child: child);
          return AppMotion.reduced(context)
              ? faded
              : ScaleTransition(
                  scale: Tween(begin: 0.25, end: 1.0).animate(shown),
                  child: faded,
                );
        },
        child: child,
      );
}
