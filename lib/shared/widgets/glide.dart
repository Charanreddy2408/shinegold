import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';

/// What the pill of a choice looks like.
enum PillLook {
  /// Where you are: the navigation, and who signs in.
  gold,

  /// On the sky, for a choice that matters less than what is above it.
  white,

  /// On a page: filters and answers, so the one gold thing stays the button.
  leaf,

  /// The tab you are on, beside a gold plus.
  soft,
}

/// The one mark of a choice: a pill that slides behind the chosen item.
///
/// It stretches a little on the way, the front edge ahead of the back one, and
/// turns round from wherever it is when somebody changes their mind. Give each
/// item its key from [builder]; sizes are read while painting, so items may be
/// of any width.
class Glide extends StatefulWidget {
  const Glide({
    super.key,
    required this.count,
    required this.index,
    required this.builder,
    this.radius = AppSpacing.radiusMd,
    this.look = PillLook.gold,
  });

  final int count;

  /// The chosen item, or a number below 0 for none.
  final int index;
  final Widget Function(BuildContext context, List<GlobalKey> keys) builder;
  final double radius;
  final PillLook look;

  @override
  State<Glide> createState() => _GlideState();
}

class _GlideState extends State<Glide> with SingleTickerProviderStateMixin {
  late final _move = AnimationController(
    vsync: this,
    duration: AppMotion.glide,
    value: 1,
  );
  late List<GlobalKey> _keys = _make();
  final _host = GlobalKey();
  Rect? _from;

  List<GlobalKey> _make() =>
      [for (var i = 0; i < widget.count; i++) GlobalKey()];

  @override
  void didUpdateWidget(Glide old) {
    super.didUpdateWidget(old);
    if (old.count != widget.count) {
      _keys = _make();
      _from = null;
      _move.value = 1;
    } else if (old.index != widget.index) {
      _from = _rectNow(old.index);
      if (_from == null || AppMotion.reduced(context)) {
        _move.value = 1;
      } else {
        _move.forward(from: 0);
      }
    }
  }

  Rect? _rectOf(int index) {
    if (index < 0 || index >= _keys.length) return null;
    final item = _keys[index].currentContext?.findRenderObject();
    final host = _host.currentContext?.findRenderObject();
    if (item is! RenderBox || host == null || !item.hasSize) return null;
    return item.localToGlobal(Offset.zero, ancestor: host) & item.size;
  }

  Rect? _rectNow(int index) {
    final to = _rectOf(index);
    final from = _from;
    final t = _move.value;
    if (to == null || from == null || t == 1) return to;
    final ahead = AppMotion.easeOut.transform(t);
    final behind = Curves.easeInOutCubic.transform(t);
    final right = to.center.dx >= from.center.dx;
    final down = to.center.dy >= from.center.dy;
    return Rect.fromLTRB(
      lerpDouble(from.left, to.left, right ? behind : ahead)!,
      lerpDouble(from.top, to.top, down ? behind : ahead)!,
      lerpDouble(from.right, to.right, right ? ahead : behind)!,
      lerpDouble(from.bottom, to.bottom, down ? ahead : behind)!,
    );
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        key: _host,
        painter: _PillPainter(
          _move,
          () => _rectNow(widget.index),
          radius: widget.radius,
          look: widget.look,
        ),
        child: widget.builder(context, _keys),
      );
}

class _PillPainter extends CustomPainter {
  _PillPainter(
    Listenable move,
    this.rect, {
    required this.radius,
    required this.look,
  }) : super(repaint: move);

  final Rect? Function() rect;
  final double radius;
  final PillLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final at = rect();
    if (at == null || at.isEmpty) return;
    ShapeDecoration(
      gradient: look == PillLook.gold ? AppColors.sunGradient : null,
      color: switch (look) {
        PillLook.gold => null,
        PillLook.white => AppColors.surfaceCard,
        PillLook.leaf || PillLook.soft => AppColors.leafSoft,
      },
      shadows: switch (look) {
        PillLook.gold => AppColors.chosenShadow,
        PillLook.white => AppColors.cardShadow,
        PillLook.leaf || PillLook.soft => const [],
      },
      shape: look == PillLook.soft
          // Round like the capsule it lies in.
          ? const StadiumBorder()
          : AppTheme.shape(
              radius,
              side: look == PillLook.leaf
                  ? const BorderSide(color: AppColors.leaf, width: 2)
                  : BorderSide.none,
            ),
    ).createBoxPainter(() {})
      ..paint(canvas, at.topLeft, ImageConfiguration(size: at.size))
      ..dispose();
  }

  // The items may have moved without this widget knowing.
  @override
  bool shouldRepaint(_PillPainter old) => true;
}
