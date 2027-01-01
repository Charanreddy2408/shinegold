import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/app_motion.dart';
import '../motion/springy.dart';

/// Press feedback for any control that takes a [WidgetStatesController].
///
/// The control dips while a finger is on it and springs back from wherever it
/// was, so quick repeated taps never jump. Reduced motion keeps
/// only the ink.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.builder});

  final Widget Function(BuildContext context, WidgetStatesController states)
      builder;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  final _states = WidgetStatesController();
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  void _onStates() {
    final pressed = _states.value.contains(WidgetState.pressed);
    if (pressed == _pressed) return;
    _pressed = pressed;
    // A control reports a change while it is being rebuilt, such as when it
    // turns disabled mid-press. That one waits for the frame to finish.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Springy(
        to: _pressed && !AppMotion.reduced(context) ? AppMotion.pressScale : 1,
        spring: AppSprings.press,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: widget.builder(context, _states),
      );
}
