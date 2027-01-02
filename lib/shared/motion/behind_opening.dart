import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The first page, made while the opening still plays in front of it.
///
/// A whole dashboard cannot be made between two frames, and the moment the
/// opening ends is when everybody looks. So the page is put together behind it,
/// one part at a time (see [InTurn]), and painted once where nobody sees it.
/// Then the opening only has to lift.
class BehindOpening extends StatefulWidget {
  const BehindOpening({super.key, required this.covered, required this.child});

  /// The opening is still in front.
  final bool covered;
  final Widget child;

  /// Everything stands, and has been painted once.
  static final ready = ValueNotifier(false);

  static bool isCovered(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Cover>()?.covered ?? false;

  /// Runs [then] once the page can be seen and has come to rest, such as what
  /// may ask the person something. At once when nothing is in front.
  static void whenOpen(BuildContext context, VoidCallback then) {
    final cover = context.getInheritedWidgetOfExactType<_Cover>();
    if (cover == null || !cover.covered) return then();
    cover.state._waiting.add(then);
  }

  /// Runs [then] behind the opening already when it has leave. If it must ask
  /// for that first, it waits like [whenOpen].
  static Future<void> withLeave(
    BuildContext context,
    Future<bool> leave,
    VoidCallback then,
  ) async {
    final has = await leave;
    if (!context.mounted) return;
    has ? then() : whenOpen(context, then);
  }

  @override
  State<BehindOpening> createState() => _BehindOpeningState();
}

class _BehindOpeningState extends State<BehindOpening> {
  /// The opening gets its own first frames to itself, while the launch screen of
  /// the phone fades off it.
  static const _start = Duration(milliseconds: 350);

  /// The opening has left by then.
  static const _rest = Duration(milliseconds: 700);

  /// For so many frames nothing new has come, and then it is painted for a few.
  static const _calm = 4, _painted = 3;

  final _waiting = <VoidCallback>[];
  late bool _built = !widget.covered;
  late bool _shown = !widget.covered;
  Duration? _since;
  int _quiet = 0;
  Timer? _open;

  @override
  void initState() {
    super.initState();
    if (!widget.covered) return;
    BehindOpening.ready.value = false;
    WidgetsBinding.instance.addPostFrameCallback(_watch);
  }

  void _watch(Duration now) {
    if (!mounted || !widget.covered) return;
    final since = _since ??= now;
    if (!_built) {
      if (now - since >= _start) setState(() => _built = true);
    } else if (_Turns.isBusy) {
      _quiet = 0;
      BehindOpening.ready.value = false;
      if (_shown) setState(() => _shown = false);
    } else {
      _quiet++;
      if (_quiet == _calm) setState(() => _shown = true);
      if (_quiet == _calm + _painted) {
        setState(() => _shown = false);
        BehindOpening.ready.value = true;
      }
    }
    WidgetsBinding.instance
      ..addPostFrameCallback(_watch)
      ..ensureVisualUpdate();
  }

  @override
  void didUpdateWidget(BehindOpening old) {
    super.didUpdateWidget(old);
    if (!old.covered || widget.covered) return;
    _built = _shown = true;
    _open = Timer(_rest, () {
      for (final then in _waiting) {
        then();
      }
      _waiting.clear();
    });
  }

  @override
  void dispose() {
    _open?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Cover(
        covered: widget.covered,
        state: this,
        child: ExcludeSemantics(
          excluding: widget.covered,
          child: Opacity(
            opacity: _shown ? 1 : 0,
            child: _built ? widget.child : const SizedBox.expand(),
          ),
        ),
      );
}

class _Cover extends InheritedWidget {
  const _Cover({
    required this.covered,
    required this.state,
    required super.child,
  });

  final bool covered;
  final _BehindOpeningState state;

  @override
  bool updateShouldNotify(_Cover old) => old.covered != covered;
}

/// A column that is too much for one frame. The first [atOnce] parts, those the
/// person sees, are there at once. The others follow one by one, a frame each.
///
/// Behind the opening every part waits for its turn.
class InTurn extends StatefulWidget {
  const InTurn({super.key, this.atOnce = 1, required this.children});

  final int atOnce;
  final List<Widget> children;

  @override
  State<InTurn> createState() => _InTurnState();
}

class _InTurnState extends State<InTurn> {
  late int _made;
  late bool _whole;

  /// The opening in front keeps moving between two parts.
  late bool _slowly;

  @override
  void initState() {
    super.initState();
    _slowly = context.getInheritedWidgetOfExactType<_Cover>()?.covered ?? false;
    _made = _slowly ? 0 : widget.atOnce;
    _whole = _made >= widget.children.length;
    if (!_whole) _Turns.join(this);
  }

  void _next() => setState(() {
        _made++;
        _whole = _made >= widget.children.length;
      });

  @override
  void dispose() {
    _Turns.leave(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...widget.children.take(
            _whole
                ? widget.children.length
                : math.min(_made, widget.children.length),
          ),
        ],
      );
}

/// One part of one column in one frame, whoever asks.
class _Turns {
  _Turns._();

  static final _queue = <_InTurnState>[];
  static bool _running = false;
  static bool _pause = false;

  static bool get isBusy => _queue.isNotEmpty;

  static void join(_InTurnState column) {
    _queue.add(column);
    if (_running) return;
    _running = true;
    _pause = false;
    WidgetsBinding.instance.addPostFrameCallback(_turn);
  }

  static void leave(_InTurnState column) => _queue.remove(column);

  static void _turn(Duration _) {
    final column = _queue.firstOrNull;
    if (column == null) {
      _running = false;
      return;
    }
    _pause = column._slowly && !_pause;
    if (!_pause) {
      column._next();
      if (column._whole) _queue.remove(column);
    }
    WidgetsBinding.instance
      ..addPostFrameCallback(_turn)
      ..ensureVisualUpdate();
  }
}
