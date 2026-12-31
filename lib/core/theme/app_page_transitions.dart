import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'app_motion.dart';

/// One transition for every page. Android follows the back gesture; elsewhere
/// the new page fades in with a short rise.
class AppPageTransitions {
  AppPageTransitions._();

  static const PageTransitionsTheme theme = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: _ReducedAware(PredictiveBackPageTransitionsBuilder()),
      TargetPlatform.iOS: _ReducedAware(CupertinoPageTransitionsBuilder()),
      TargetPlatform.macOS: _ReducedAware(_FadeRise()),
      TargetPlatform.windows: _ReducedAware(_FadeRise()),
      TargetPlatform.linux: _ReducedAware(_FadeRise()),
      TargetPlatform.fuchsia: _ReducedAware(_FadeRise()),
    },
  );
}

/// Swaps movement for a plain fade when the phone asks for less motion.
class _ReducedAware extends PageTransitionsBuilder {
  const _ReducedAware(this.inner);

  final PageTransitionsBuilder inner;

  @override
  Duration get transitionDuration => inner.transitionDuration;

  @override
  Duration get reverseTransitionDuration => inner.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      inner.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduced(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    return inner.buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

class _FadeRise extends PageTransitionsBuilder {
  const _FadeRise();

  @override
  Duration get transitionDuration => AppMotion.quick;

  @override
  Duration get reverseTransitionDuration => AppMotion.exit;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final eased = animation.drive(CurveTween(curve: AppMotion.easeOut));
    return FadeTransition(
      opacity: eased,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.02), end: Offset.zero)
            .animate(eased),
        child: child,
      ),
    );
  }
}
