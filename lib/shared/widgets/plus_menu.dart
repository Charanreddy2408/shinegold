import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import 'press_scale.dart';
import 'stat_tile.dart';

/// One thing the plus can start.
class PlusAction {
  const PlusAction({
    required this.icon,
    required this.title,
    required this.line,
    required this.run,
  });

  final IconData icon;
  final String title;

  /// What it asks for, or which one it is about.
  final String line;
  final VoidCallback run;
}

/// The gold plus of the navigation. [turn] goes from 0, a plus, to 1, a cross.
class PlusButton extends StatelessWidget {
  const PlusButton({
    super.key,
    required this.onPressed,
    this.turn = const AlwaysStoppedAnimation(0),
    this.open = false,
  });

  static const double size = 64;

  final VoidCallback onPressed;
  final Animation<double> turn;
  final bool open;

  @override
  Widget build(BuildContext context) => TooltipVisibility(
        // Open, it would cover the bubble.
        visible: !open,
        child: Tooltip(
          message: context.l10n.addSomething,
          preferBelow: false,
          excludeFromSemantics: true,
          child: Semantics(
            button: true,
            expanded: open,
            label: open ? context.l10n.close : context.l10n.addSomething,
            child: PressScale(
              builder: (_, states) => DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.sunGradient,
                  boxShadow: AppColors.sunShadow,
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    statesController: states,
                    onTap: onPressed,
                    child: SizedBox.square(
                      dimension: size,
                      child: RotationTransition(
                        // An eighth of a turn makes a cross of a plus.
                        turns: turn.drive(Tween(begin: 0, end: 0.125)),
                        child: const Icon(
                          Icons.add_rounded,
                          size: 32,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Opens a small bubble out of the plus at [plus], with [actions] in it. The
/// bubble stands above the plus, or [beside] it when the plus is in a rail. It
/// closes first, so going back from what was started lands on the page.
Future<void> showPlusMenu(
  BuildContext context, {
  required GlobalKey plus,
  required List<PlusAction> actions,
  bool beside = false,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final button = plus.currentContext?.findRenderObject() as RenderBox?;
  if (button == null || !button.hasSize) return;
  final at = button.localToGlobal(
        Offset.zero,
        ancestor: navigator.context.findRenderObject(),
      ) &
      button.size;
  // A message from the page would lie half under the bubble.
  ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
  final chosen = await navigator.push(
    _PlusRoute(
      at: at,
      actions: actions,
      beside: beside,
      label: context.l10n.close,
      still: AppMotion.reduced(context),
    ),
  );
  if (context.mounted) chosen?.run();
}

class _PlusRoute extends PopupRoute<PlusAction> {
  _PlusRoute({
    required this.at,
    required this.actions,
    required this.beside,
    required this.label,
    required this.still,
  });

  final Rect at;
  final List<PlusAction> actions;
  final bool beside;
  final String label;
  final bool still;

  @override
  Color get barrierColor => AppColors.ink.withValues(alpha: 0.4);

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => label;

  @override
  Duration get transitionDuration => AppMotion.quick;

  @override
  Duration get reverseTransitionDuration => AppMotion.exit;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) =>
      _PlusMenu(
        at: at,
        actions: actions,
        beside: beside,
        still: still,
        animation: CurvedAnimation(
          parent: animation,
          curve: AppMotion.easeOut,
          reverseCurve: AppMotion.easeOut.flipped,
        ),
      );
}

class _PlusMenu extends StatefulWidget {
  const _PlusMenu({
    required this.at,
    required this.actions,
    required this.beside,
    required this.still,
    required this.animation,
  });

  final Rect at;
  final List<PlusAction> actions;
  final bool beside;
  final bool still;
  final Animation<double> animation;

  @override
  State<_PlusMenu> createState() => _PlusMenuState();
}

class _PlusMenuState extends State<_PlusMenu> {
  static const double _width = 320;

  /// Between the plus and the bubble. The tip reaches into it.
  static const double _gap = AppSpacing.lg;
  static const double _tip = 20;

  Size? _size;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    // A phone was turned or a window resized: the plus is somewhere else now.
    if (_size != null && _size != size) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.pop(context);
      });
    }
    _size ??= size;
  }

  @override
  Widget build(BuildContext context) {
    final at = widget.at;
    final screen = _size!;
    final safe = MediaQuery.viewPaddingOf(context);
    const side = AppSpacing.lg;
    final double left;
    final double? top;
    final double? bottom;
    final double width;
    final double height;
    final Alignment origin;
    final Widget tip;
    if (widget.beside) {
      left = at.right + _gap;
      top = math.max(safe.top + side, at.top - AppSpacing.sm);
      bottom = null;
      width = math.min(_width, screen.width - left - side);
      height = screen.height - top - safe.bottom - side;
      origin = Alignment.topLeft;
      tip = Positioned(
        left: -_tip / 2 + 2,
        top: at.center.dy - top - _tip / 2,
        child: const _Tip(),
      );
    } else {
      width = math.min(_width, screen.width - 2 * side);
      left = (at.center.dx - width / 2)
          .clamp(side, screen.width - width - side)
          .toDouble();
      top = null;
      bottom = screen.height - at.top + _gap;
      height = at.top - _gap - safe.top - side;
      origin = Alignment((at.center.dx - left) / width * 2 - 1, 1);
      tip = Positioned(
        left: at.center.dx - left - _tip / 2,
        bottom: -_tip / 2 + 2,
        child: const _Tip(),
      );
    }

    final bubble = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
              boxShadow: AppColors.floatShadow,
            ),
          ),
        ),
        tip,
        Material(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              children: [
                for (final (i, action) in widget.actions.indexed) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      indent: _Row.indent,
                      endIndent: AppSpacing.lg,
                    ),
                  _Row(
                    action: action,
                    onTap: () => Navigator.pop(context, action),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: context.l10n.addSomething,
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: top,
            bottom: bottom,
            width: width,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: math.max(0, height)),
              child: FadeTransition(
                opacity: widget.animation,
                child: widget.still
                    ? bubble
                    : ScaleTransition(
                        scale:
                            widget.animation.drive(Tween(begin: 0.92, end: 1)),
                        alignment: origin,
                        child: bubble,
                      ),
              ),
            ),
          ),
          // Lies exactly on the one in the navigation, and is not dimmed.
          Positioned.fromRect(
            rect: at,
            child: PlusButton(
              open: true,
              turn: widget.still
                  ? const AlwaysStoppedAnimation(1)
                  : widget.animation,
              onPressed: () => unawaited(Navigator.maybePop(context)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The corner of the bubble that points at the plus.
class _Tip extends StatelessWidget {
  const _Tip();

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: math.pi / 4,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.all(Radius.circular(4)),
          ),
          child: SizedBox.square(dimension: _PlusMenuState._tip),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.action, required this.onTap});

  static const double indent = 72;

  final PlusAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                spacing: AppSpacing.lg,
                children: [
                  TintIcon(icon: action.icon),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(action.title, style: text.titleMedium),
                        Text(
                          action.line,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
