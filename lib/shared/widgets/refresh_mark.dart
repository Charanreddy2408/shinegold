import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../utils/l10n_ext.dart';
import 'icon_swap.dart';

/// The round arrow that looks again. It turns while it works, always one whole
/// turn or more: an answer that comes at once would look like nothing happened.
/// Then it is a tick for a moment. When it did not work there is no tick.
class RefreshMark extends StatefulWidget {
  const RefreshMark({super.key, required this.busy, required this.onRefresh});

  /// Something else is already looking.
  final bool busy;

  /// Returns whether it worked.
  final Future<bool> Function() onRefresh;

  static const turn = Duration(milliseconds: 800);
  static const tick = Duration(milliseconds: 1200);

  @override
  State<RefreshMark> createState() => _RefreshMarkState();
}

class _RefreshMarkState extends State<RefreshMark>
    with SingleTickerProviderStateMixin {
  late final _turn =
      AnimationController(vsync: this, duration: RefreshMark.turn);
  bool _working = false;
  bool _done = false;
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    _turn.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_working) return;
    _tick?.cancel();
    setState(() {
      _working = true;
      _done = false;
    });
    final still = AppMotion.reduced(context);
    if (!still) unawaited(_turn.repeat());
    final results = await Future.wait([
      widget.onRefresh().catchError((Object _) => false),
      Future<bool>.delayed(RefreshMark.turn, () => true),
    ]);
    if (!mounted) return;
    // To the top again, never stopped half way round.
    if (!still) await _turn.forward().orCancel.catchError((_) {});
    if (!mounted) return;
    _turn.value = 0;
    setState(() {
      _working = false;
      _done = results.first;
    });
    if (!_done) return;
    _tick = Timer(RefreshMark.tick, () {
      if (mounted) setState(() => _done = false);
    });
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: context.l10n.refresh,
        onPressed: _working || widget.busy ? null : _refresh,
        disabledColor: AppColors.leaf,
        icon: RotationTransition(
          turns: _turn,
          child: IconSwap.icon(
            _done ? Icons.check_rounded : Icons.refresh_rounded,
          ),
        ),
      );
}
