import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';

/// The parts of a page come in one after the other, from a little below. Once,
/// when the page opens; never again while it is open.
///
/// Only the first few move: the rest is under the edge of the screen. With
/// reduced motion they only fade.
class Rise extends StatefulWidget {
  const Rise({super.key, required this.index, required this.child});

  /// All of [children], each in its turn.
  static List<Widget> all(List<Widget> children) => [
        for (final (i, child) in children.indexed)
          i < _most ? Rise(key: child.key, index: i, child: child) : child,
      ];

  static const _most = 6;

  final int index;
  final Widget child;

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  static const _far = 14.0;

  late final Duration _wait = AppMotion.stagger * widget.index;
  late final _way = AnimationController(
    vsync: this,
    duration: _wait + AppMotion.sheet,
  )..forward();
  late final _in = CurvedAnimation(
    parent: _way,
    curve: Interval(
      _wait.inMilliseconds / _way.duration!.inMilliseconds,
      1,
      curve: AppMotion.easeOut,
    ),
  );

  @override
  void dispose() {
    _in.dispose();
    _way.dispose();
    super.dispose();
  }

  /// Or it would come in again each time somebody scrolls back up.
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final still = AppMotion.reduced(context);
    return FadeTransition(
      opacity: _in,
      child: AnimatedBuilder(
        animation: _in,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, still ? 0 : _far * (1 - _in.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
