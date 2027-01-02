import 'dart:async';

import 'package:flutter/material.dart';

/// Keeps the page under it fresh without showing that it does. What is on the
/// screen stays there, and only what is new changes.
///
/// It looks again when the page is pulled down, when its tab or page comes back
/// to the front, and when the person returns to the app. A pull only stretches
/// the page a little. When looking fails the page says so itself, with
/// [SavedNotice].
class QuietRefresh extends StatefulWidget {
  const QuietRefresh({
    super.key,
    required this.onRefresh,
    this.onReturn,
    this.showsWork = false,
    required this.child,
  });

  final Future<void> Function() onRefresh;

  /// For a page whose [onRefresh] may ask something, such as where the person
  /// is. That belongs to a pull only.
  final Future<void> Function()? onReturn;

  /// Somebody waits for this one answer, such as whether a payment arrived. A
  /// circle says that it is being asked.
  final bool showsWork;
  final Widget child;

  /// How far a pull must go to count, in pixels.
  static const pull = 72.0;

  /// Newer than this is fresh enough for a page that is opened again.
  static const fresh = Duration(minutes: 1);

  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  @override
  State<QuietRefresh> createState() => _QuietRefreshState();
}

class _QuietRefreshState extends State<QuietRefresh> {
  /// A page loads by itself the first time.
  DateTime _last = QuietRefresh.now();
  bool _inFront = true;
  double _pulled = 0;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _returned);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inFront = TickerMode.valuesOf(context).enabled;
    if (inFront && !_inFront) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _returned());
    }
    _inFront = inFront;
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  void _returned() {
    if (!mounted || !_inFront) return;
    if (QuietRefresh.now().difference(_last) < QuietRefresh.fresh) return;
    _last = QuietRefresh.now();
    unawaited((widget.onReturn ?? widget.onRefresh)());
  }

  Future<void> _refresh() {
    _last = QuietRefresh.now();
    return widget.onRefresh();
  }

  /// One pull looks once, as soon as it has gone far enough.
  bool _onScroll(ScrollNotification scroll) {
    final at = scroll.metrics;
    if (scroll.depth != 0 || at.axis != Axis.vertical) return false;
    final before = _pulled;
    switch (scroll) {
      case ScrollStartNotification():
        _pulled = 0;
        return false;
      // Android stops at the top and reports what is left of the movement.
      case OverscrollNotification(:final overscroll, dragDetails: _?):
        if (at.pixels <= at.minScrollExtent) _pulled -= overscroll;
      // An iPhone goes on past the top.
      case ScrollUpdateNotification(dragDetails: _?)
          when at.pixels < at.minScrollExtent:
        _pulled = at.minScrollExtent - at.pixels;
      default:
        return false;
    }
    if (before < QuietRefresh.pull && _pulled >= QuietRefresh.pull) {
      _pulled = double.infinity;
      unawaited(_refresh());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => widget.showsWork
      ? RefreshIndicator(onRefresh: _refresh, child: widget.child)
      : NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: widget.child,
        );
}
