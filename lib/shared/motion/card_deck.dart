import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import 'springy.dart';

/// Cards on a pile, the next ones peeping out behind. Push the top one aside
/// with a finger and it goes to the back; the others come forward. When a card
/// is gone for good, the next one rises into its place.
///
/// The pile is as high as the card on top.
class CardDeck<T> extends StatefulWidget {
  const CardDeck({
    super.key,
    required this.items,
    required this.idOf,
    required this.builder,
  });

  final List<T> items;
  final Object Function(T item) idOf;
  final Widget Function(BuildContext context, T item) builder;

  @override
  State<CardDeck<T>> createState() => _CardDeckState<T>();
}

class _CardDeckState<T> extends State<CardDeck<T>>
    with SingleTickerProviderStateMixin {
  static const _seen = 3;
  static const _peep = 10.0;
  static const _flick = 500.0;

  /// How far the top card is pushed aside, in card widths.
  late final AnimationController _aside;

  /// The cards that went to the back, in the order they went.
  final _passed = <Object>[];
  double _width = 1;

  List<T> get _pile {
    final rest = [
      for (final item in widget.items)
        if (!_passed.contains(widget.idOf(item))) item,
    ];
    final back = [
      for (final id in _passed)
        ...widget.items.where((item) => widget.idOf(item) == id),
    ];
    return [...rest, ...back];
  }

  @override
  void initState() {
    super.initState();
    _aside = AnimationController.unbounded(vsync: this, value: 0);
  }

  @override
  void dispose() {
    _aside.dispose();
    super.dispose();
  }

  void _letGo(DragEndDetails end) {
    final speed = end.primaryVelocity ?? 0;
    final goes = _aside.value.abs() > 0.28 ||
        (speed.abs() > _flick && speed.sign == _aside.value.sign);
    if (!goes) {
      unawaited(
        _aside.animateWith(
          springTo(AppSprings.panel, _aside, 0, velocity: speed / _width),
        ),
      );
      return;
    }
    unawaited(_toBack(_aside.value.sign, speed / _width));
  }

  Future<void> _toBack(double side, double speed) async {
    final id = widget.idOf(_pile.first);
    if (!AppMotion.reduced(context)) {
      await _aside
          .animateWith(
            springTo(AppSprings.panel, _aside, side * 1.15, velocity: speed),
          )
          .orCancel
          .catchError((_) {});
    }
    if (!mounted) return;
    setState(() {
      _passed
        ..remove(id)
        ..add(id);
      _aside.value = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pile = _pile;
    final shown = pile.take(_seen).toList();
    if (shown.isEmpty) return const SizedBox.shrink();
    final behind = shown.length - 1;
    return LayoutBuilder(
      builder: (context, box) {
        _width = math.max(1, box.maxWidth);
        return Padding(
          padding: EdgeInsets.only(top: _peep * behind),
          // All as tall as the tallest, so nothing moves when one passes.
          child: IntrinsicHeight(
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                for (var i = behind; i >= 0; i--)
                  if (i == 0)
                    _top(shown.first, canPass: behind > 0)
                  else
                    ExcludeSemantics(
                      key: ValueKey(widget.idOf(shown[i])),
                      child: IgnorePointer(child: _under(shown[i], i)),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Comes forward while the top card is pushed aside, and the rest of the way
  /// on a spring.
  Widget _under(T item, int depth) => Springy(
        to: depth.toDouble(),
        from: depth + 1,
        spring: AppSprings.panel,
        builder: (_, at, child) => AnimatedBuilder(
          animation: _aside,
          builder: (_, child) {
            final deep = at - _aside.value.abs().clamp(0, 1);
            return Transform.translate(
              offset: Offset(0, -_peep * deep),
              child: Transform.scale(
                scale: 1 - 0.05 * deep,
                alignment: Alignment.topCenter,
                child: child,
              ),
            );
          },
          child: child,
        ),
        child: RepaintBoundary(child: widget.builder(context, item)),
      );

  Widget _top(T item, {required bool canPass}) {
    final card = RepaintBoundary(child: widget.builder(context, item));
    return KeyedSubtree(
      key: ValueKey(widget.idOf(item)),
      child: !canPass
          ? card
          : GestureDetector(
              onHorizontalDragStart: (_) => _aside.stop(),
              onHorizontalDragUpdate: (drag) =>
                  _aside.value += drag.primaryDelta! / _width,
              onHorizontalDragEnd: _letGo,
              child: AnimatedBuilder(
                animation: _aside,
                builder: (_, child) => Transform.translate(
                  offset: Offset(_aside.value * _width, 0),
                  child: Transform.rotate(
                    angle: _aside.value * 0.12,
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                ),
                child: card,
              ),
            ),
    );
  }
}
