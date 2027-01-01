import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../../core/theme/app_motion.dart';

/// A number that follows [to] on a spring. Change [to] at any moment: it turns
/// round from where it is, at the speed it has.
///
/// Reduced motion puts it there at once.
class Springy extends StatefulWidget {
  const Springy({
    super.key,
    required this.to,
    this.from,
    this.spring = AppSprings.layout,
    required this.builder,
    this.child,
  });

  final double to;

  /// Where it starts the first time. Without it, it is there from the start.
  final double? from;
  final SpringDescription spring;
  final ValueWidgetBuilder<double> builder;
  final Widget? child;

  @override
  State<Springy> createState() => _SpringyState();
}

class _SpringyState extends State<Springy> with SingleTickerProviderStateMixin {
  late final _at = AnimationController.unbounded(
    vsync: this,
    value: widget.from ?? widget.to,
  );
  bool _begun = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    if (_at.value != widget.to) _go();
  }

  @override
  void didUpdateWidget(Springy old) {
    super.didUpdateWidget(old);
    if (old.to != widget.to) _go();
  }

  void _go() {
    if (AppMotion.reduced(context)) {
      _at.value = widget.to;
    } else {
      _at.animateWith(springTo(widget.spring, _at, widget.to));
    }
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _at,
        builder: (context, child) => widget.builder(context, _at.value, child),
        child: widget.child,
      );
}

/// From where [at] is now, with its own speed or the finger's [velocity], to
/// [end], and exactly there when it stops.
SpringSimulation springTo(
  SpringDescription spring,
  AnimationController at,
  double end, {
  double? velocity,
}) =>
    SpringSimulation(
      spring,
      at.value,
      end,
      velocity ?? (at.isAnimating ? at.velocity : 0),
      snapToEnd: true,
      tolerance: const Tolerance(distance: 0.002, velocity: 0.02),
    );
