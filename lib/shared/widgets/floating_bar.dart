import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import 'plus_menu.dart';

/// The navigation of a phone: the tabs in one white pill, and the gold plus in
/// a circle of its own beside it.
///
/// With [open] going from 0 to 1 the pill reaches under the plus, and the two
/// grow upwards into one white card with [menu] in it. Nothing in the bar moves
/// on the way: the card only grows around it, so a tab or the cross is where
/// the finger left it.
///
/// Only painting changes while it grows. Everything is laid out once, at the
/// size of the whole card.
class FloatingBar extends StatelessWidget {
  const FloatingBar({
    super.key,
    required this.open,
    required this.tabs,
    required this.plus,
    required this.onPull,
    required this.onLetGo,
    this.menu,
  });

  final Animation<double> open;
  final Widget tabs;
  final Widget plus;

  /// Left out while the bar is closed.
  final Widget? menu;

  /// The finger took the card this much of its way up, or down when below 0.
  final ValueChanged<double> onPull;

  /// The finger let go, at so many ways in a second.
  final ValueChanged<double> onLetGo;

  static const double height = PlusButton.size;

  /// Between the pill and the plus, and from the plus to the edge of the card.
  static const double gap = AppSpacing.sm;
  static const double _maxWidth = 480;

  /// From the foot of the screen to the bar: clear of the phone's own bar, and
  /// never on the edge.
  static double foot(BuildContext context) =>
      math.max(MediaQuery.viewPaddingOf(context).bottom, AppSpacing.sm) + gap;

  @override
  Widget build(BuildContext context) {
    final shape = _CardShape(open);
    return Padding(
      // The card is as much wider than the bar as it stands out around it.
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg - gap,
        MediaQuery.viewPaddingOf(context).top + AppSpacing.lg,
        AppSpacing.lg - gap,
        foot(context) - gap,
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth + 2 * gap),
          child: CustomPaint(
            painter: _CardPainter(shape),
            child: _Pull(
              onPull: onPull,
              onLetGo: onLetGo,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  ClipRRect(
                    clipper: _CardClipper(shape),
                    // The white between the buttons belongs to the card, not to
                    // the page behind it.
                    child: MetaData(
                      behavior: HitTestBehavior.opaque,
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (menu != null) Flexible(child: menu!),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                gap + AppSpacing.xs,
                                gap + AppSpacing.xs,
                                height + 2 * gap + AppSpacing.xs,
                                gap + AppSpacing.xs,
                              ),
                              child: SizedBox(
                                height: height - 2 * AppSpacing.xs,
                                child: tabs,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(right: gap, bottom: gap, child: plus),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The card follows the finger, up from the bar and down again.
class _Pull extends StatelessWidget {
  const _Pull({
    required this.onPull,
    required this.onLetGo,
    required this.child,
  });

  final ValueChanged<double> onPull;
  final ValueChanged<double> onLetGo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // How far the top edge goes. Nothing yet while the menu is not laid out.
    double part(double pixels) {
      final way =
          context.size!.height - FloatingBar.height - 2 * FloatingBar.gap;
      return way < FloatingBar.height ? 0 : -pixels / way;
    }

    return GestureDetector(
      excludeFromSemantics: true,
      onVerticalDragStart: (_) {},
      onVerticalDragUpdate: (drag) {
        final by = part(drag.delta.dy);
        // The first pull up only asks for the menu.
        onPull(by == 0 && drag.delta.dy < 0 ? 0.001 : by);
      },
      onVerticalDragEnd: (drag) =>
          onLetGo(part(drag.velocity.pixelsPerSecond.dy)),
      child: child,
    );
  }
}

/// The white of the bar at any moment, in the box of the whole card.
class _CardShape {
  const _CardShape(this.open);

  final Animation<double> open;

  RRect of(Size card) {
    final t = open.value.clamp(0.0, 1.0);
    const gap = FloatingBar.gap;
    const height = FloatingBar.height;
    // First it takes the plus in, then it is free to grow.
    final join = AppMotion.easeOut.transform((t / 0.36).clamp(0.0, 1.0));
    final around = gap * (1 - join);
    return RRect.fromLTRBR(
      around,
      ui.lerpDouble(card.height - gap - height, 0, t)!,
      card.width - ui.lerpDouble(height + 2 * gap, 0, join)!,
      card.height - around,
      // Round the plus and the card alike.
      Radius.circular(height / 2 + gap - around),
    );
  }
}

class _CardPainter extends CustomPainter {
  _CardPainter(this.shape) : super(repaint: shape.open);

  final _CardShape shape;

  @override
  void paint(Canvas canvas, Size size) {
    final card = shape.of(size);
    for (final shadow in AppColors.floatShadow) {
      canvas.drawRRect(card.shift(shadow.offset), shadow.toPaint());
    }
    canvas.drawRRect(card, Paint()..color = AppColors.surfaceCard);
  }

  // The corners beside the card are the page.
  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_CardPainter old) => old.shape.open != shape.open;
}

class _CardClipper extends CustomClipper<RRect> {
  _CardClipper(this.shape) : super(reclip: shape.open);

  final _CardShape shape;

  @override
  RRect getClip(Size size) => shape.of(size);

  @override
  bool shouldReclip(_CardClipper old) => old.shape.open != shape.open;
}

/// The page on its way under the bar: it goes out of focus and into the light,
/// a little more with every band.
class BarMist extends StatelessWidget {
  const BarMist({super.key});

  /// How strong, and how high. The last one reaches down to the edge.
  static const _bands = [(1.0, 12.0), (2.5, 12.0), (5.0, 16.0)];

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: SizedBox(
          height: FloatingBar.foot(context) + FloatingBar.height + 24,
          child: BackdropGroup(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Column(
                  children: [
                    for (final (sigma, height) in _bands)
                      SizedBox(height: height, child: _Blurred(sigma)),
                    const Expanded(child: _Blurred(9)),
                  ],
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.canvasClear, AppColors.canvas],
                      stops: [0, 0.9],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Blurred extends StatelessWidget {
  const _Blurred(this.sigma);

  final double sigma;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: BackdropFilter.grouped(
          filter: ui.ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: TileMode.mirror,
          ),
          child: const SizedBox.expand(),
        ),
      );
}

/// The page behind the open card: out of focus and a little darker, so the eye
/// goes to the card. A tap on it closes the card.
class PlusScrim extends StatelessWidget {
  const PlusScrim({super.key, required this.open, required this.onTap});

  final Animation<double> open;
  final VoidCallback onTap;

  static const double _sigma = 16;

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    return ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedBuilder(
          animation: open,
          builder: (_, __) {
            final t = open.value.clamp(0.0, 1.0);
            final tint = ColoredBox(
              color: AppColors.leafDeep.withValues(alpha: 0.18 * t),
              child: const SizedBox.expand(),
            );
            // Under half a pixel there is nothing to see of it.
            final sigma = still ? 0.0 : _sigma * t;
            return ClipRect(
              child: BackdropFilter(
                enabled: sigma > 0.5,
                filter: ui.ImageFilter.blur(
                  sigmaX: math.max(sigma, 0.5),
                  sigmaY: math.max(sigma, 0.5),
                  tileMode: TileMode.mirror,
                ),
                child: tint,
              ),
            );
          },
        ),
      ),
    );
  }
}
