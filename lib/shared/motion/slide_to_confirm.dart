import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/bottom_action.dart';
import '../widgets/shine_buttons.dart';
import '../widgets/sun_loader.dart';
import 'drawn_check.dart';
import 'springy.dart';

/// For what cannot be taken back, such as money that arrived: the finger pulls
/// the gold across instead of tapping it by mistake. It follows the finger, can
/// be caught on its way back, and a quick flick is enough.
///
/// With a screen reader on it is an ordinary button.
class SlideToConfirm extends StatefulWidget {
  const SlideToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
  });

  final String label;

  /// Does it, and says whether it worked. If not, the gold slides back.
  final Future<bool> Function() onConfirmed;

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

/// The slide at the foot of a page. It stays until the tick is drawn, then
/// folds away, even though the page has already moved on.
class SlideAction extends StatefulWidget {
  const SlideAction({
    super.key,
    required this.show,
    required this.label,
    required this.onConfirmed,
  });

  final bool show;
  final String label;
  final Future<bool> Function() onConfirmed;

  @override
  State<SlideAction> createState() => _SlideActionState();
}

class _SlideActionState extends State<SlideAction> {
  static const _stays = Duration(milliseconds: 1100);

  bool _busy = false;
  Timer? _leave;

  @override
  void dispose() {
    _leave?.cancel();
    super.dispose();
  }

  Future<bool> _confirm() async {
    setState(() => _busy = true);
    final worked = await widget.onConfirmed();
    if (!mounted) return worked;
    if (worked) {
      _leave = Timer(_stays, () => setState(() => _busy = false));
    } else {
      setState(() => _busy = false);
    }
    return worked;
  }

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.sheet,
        curve: AppMotion.easeOut,
        alignment: Alignment.topCenter,
        child: widget.show || _busy
            ? BottomAction(
                child: SlideToConfirm(
                  label: widget.label,
                  onConfirmed: _confirm,
                ),
              )
            : const SizedBox(width: double.infinity),
      );
}

enum _Stage { waiting, sending, done }

class _SlideToConfirmState extends State<SlideToConfirm>
    with SingleTickerProviderStateMixin {
  static const _height = 64.0;
  static const _thumb = 56.0;
  static const _edge = (_height - _thumb) / 2;

  /// Let go past here and it goes on by itself.
  static const _enough = 0.75;
  static const _flick = 700.0;

  late final AnimationController _at;
  _Stage _stage = _Stage.waiting;
  double _way = 1;

  @override
  void initState() {
    super.initState();
    _at = AnimationController.unbounded(vsync: this, value: 0);
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  void _spring(double to, {double? velocity}) {
    if (AppMotion.reduced(context)) {
      _at.value = to;
    } else {
      unawaited(
        _at.animateWith(
          springTo(AppSprings.panel, _at, to, velocity: velocity),
        ),
      );
    }
  }

  void _drag(DragUpdateDetails drag) {
    if (_stage != _Stage.waiting) return;
    _at.value = (_at.value + drag.primaryDelta! / _way).clamp(0, 1);
  }

  void _letGo(DragEndDetails end) {
    if (_stage != _Stage.waiting) return;
    final speed = end.primaryVelocity ?? 0;
    if (_at.value >= _enough || (speed > _flick && _at.value > 0.2)) {
      unawaited(_confirm(velocity: speed / _way));
    } else {
      _spring(0, velocity: speed / _way);
    }
  }

  /// A tap shows which way it goes.
  void _hint() {
    if (_stage == _Stage.waiting && !AppMotion.reduced(context)) {
      _spring(0, velocity: 3);
    }
  }

  Future<void> _confirm({double? velocity}) async {
    if (_stage != _Stage.waiting) return;
    setState(() => _stage = _Stage.sending);
    unawaited(HapticFeedback.mediumImpact());
    _spring(1, velocity: velocity);
    final worked = await widget.onConfirmed();
    if (!mounted) return;
    setState(() => _stage = worked ? _Stage.done : _Stage.waiting);
    if (!worked) _spring(0);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.accessibleNavigationOf(context)) {
      return ShinePrimaryButton(
        label: widget.label,
        isLoading: _stage == _Stage.sending,
        onPressed: _stage == _Stage.done ? null : () => unawaited(_confirm()),
      );
    }
    final label = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _thumb + AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Text(
        widget.label,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      label: widget.label,
      onTap: () => unawaited(_confirm()),
      child: GestureDetector(
        onTap: _hint,
        onHorizontalDragStart: (_) => _at.stop(),
        onHorizontalDragUpdate: _drag,
        onHorizontalDragEnd: _letGo,
        onHorizontalDragCancel: () {
          if (_stage == _Stage.waiting) _spring(0);
        },
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: AppColors.sunSoft,
            shape: AppTheme.shape(
              AppSpacing.radiusLg,
              side: const BorderSide(color: AppColors.sun),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: _height,
              minWidth: double.infinity,
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                _way = box.maxWidth - _thumb - 2 * _edge;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    FadeTransition(
                      opacity: _at.drive(_Away()),
                      child: label,
                    ),
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _at,
                        builder: (_, thumb) {
                          // A spring may swing a little past either end.
                          final at = _at.value.clamp(0.0, 1.0);
                          return Padding(
                            padding: EdgeInsets.fromLTRB(
                              _edge,
                              _edge,
                              _edge + _way * (1 - at),
                              _edge,
                            ),
                            child: thumb,
                          );
                        },
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            gradient: AppColors.sunGradient,
                            shadows: AppColors.chosenShadow,
                            shape: AppTheme.shape(
                              AppSpacing.inner(AppSpacing.radiusLg, _edge),
                            ),
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: SizedBox.square(
                              dimension: _thumb,
                              child: Center(child: _face()),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _face() => switch (_stage) {
        _Stage.waiting => const Icon(
            Icons.keyboard_double_arrow_right_rounded,
            size: 28,
            color: AppColors.ink,
          ),
        _Stage.sending => const SunLoader(size: 28),
        _Stage.done => const DrawnCheck(size: 36),
      };
}

/// The words are gone before the gold reaches them.
class _Away extends Animatable<double> {
  @override
  double transform(double t) => (1 - t * 2.2).clamp(0, 1);
}
