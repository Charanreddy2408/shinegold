import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';

/// A short shake of the head, each time [on] becomes something else: "no, not
/// that". With [atOnce] also when it appears. Reduced motion leaves it still.
///
/// The swings are those of transitions.dev: two wide ones, a short one, rest.
class Nudge extends StatefulWidget {
  const Nudge({
    super.key,
    required this.on,
    this.atOnce = true,
    required this.child,
  });

  final Object on;
  final bool atOnce;
  final Widget child;

  @override
  State<Nudge> createState() => _NudgeState();
}

class _NudgeState extends State<Nudge> with SingleTickerProviderStateMixin {
  static Animatable<double> _swing(double from, double to) =>
      Tween(begin: from, end: to).chain(CurveTween(curve: AppMotion.easeOut));

  static final _swings = TweenSequence<double>([
    TweenSequenceItem(tween: _swing(0, 6), weight: 80),
    TweenSequenceItem(tween: _swing(6, -6), weight: 80),
    TweenSequenceItem(tween: _swing(-6, 4), weight: 60),
    TweenSequenceItem(tween: _swing(4, 0), weight: 60),
  ]);

  late final _shake =
      AnimationController(vsync: this, duration: AppMotion.shake);
  late final _at = _shake.drive(_swings);
  bool _begun = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    if (widget.atOnce) _start();
  }

  @override
  void didUpdateWidget(Nudge old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _start();
  }

  void _start() {
    if (!AppMotion.reduced(context)) _shake.forward(from: 0);
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _at,
        builder: (_, child) => Transform.translate(
          offset: Offset(_at.value, 0),
          child: child,
        ),
        child: widget.child,
      );
}
