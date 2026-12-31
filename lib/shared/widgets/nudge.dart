import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';

/// A short shake of the head when it appears, and again when [message] is
/// another one: "no, not that". Reduced motion leaves it still.
class Nudge extends StatefulWidget {
  const Nudge({super.key, required this.message, required this.child});

  final String message;
  final Widget child;

  @override
  State<Nudge> createState() => _NudgeState();
}

class _NudgeState extends State<Nudge> with SingleTickerProviderStateMixin {
  static const _far = 6.0;
  static const _times = 2.5;

  late final _shake =
      AnimationController(vsync: this, duration: AppMotion.shake);
  bool _begun = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    _start();
  }

  @override
  void didUpdateWidget(Nudge old) {
    super.didUpdateWidget(old);
    if (old.message != widget.message) _start();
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
        animation: _shake,
        // Swings less and less, and ends exactly where it began.
        builder: (_, child) => Transform.translate(
          offset: Offset(
            math.sin(_shake.value * _times * 2 * math.pi) *
                _far *
                (1 - _shake.value),
            0,
          ),
          child: child,
        ),
        child: widget.child,
      );
}
