import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_motion.dart';

/// The grey shapes of a page melt into what they stood for, instead of being
/// replaced between two frames.
///
/// Put it once around a page. Whenever the last shapes in it make way, a
/// picture of them stays on top and dissolves. The page itself is not touched,
/// so it can be used at once and a slow phone has almost nothing to draw.
/// With reduced motion the page is simply there.
class SkeletonReveal extends StatefulWidget {
  const SkeletonReveal({super.key, this.ground, required this.child});

  /// The colour behind the page. Without one, such as over the sky, the page
  /// comes up out of nothing while the shapes go.
  final Color? ground;
  final Widget child;

  static SkeletonRevealState? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_Scope>()?.state;

  @override
  State<SkeletonReveal> createState() => SkeletonRevealState();
}

class SkeletonRevealState extends State<SkeletonReveal>
    with SingleTickerProviderStateMixin {
  late final _way = AnimationController(
    vsync: this,
    duration: AppMotion.dissolve,
    value: 1,
  );
  late final _in = CurvedAnimation(parent: _way, curve: Curves.easeInOut);
  final _plate = GlobalKey();
  final _last = ValueNotifier<ui.Image?>(null);
  final _shapes = <Object>{};

  /// The shapes that were there before some of them went, in this frame.
  Set<Object>? _others;
  bool _leaving = false;

  @visibleForTesting
  bool get isMelting => _last.value != null;

  void add(Object shape) => _shapes.add(shape);

  void remove(Object shape) {
    _shapes.remove(shape);
    // The whole page goes, or nothing may move.
    if (_leaving || AppMotion.reduced(context)) return;
    if (_others case final others?) {
      others.remove(shape);
      return;
    }
    _others = {..._shapes};
    _forget();
    _last.value = _take();
    if (_last.value != null) _way.value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Others that stay: one was only scrolled out of sight.
      final gone = _others?.isEmpty ?? false;
      _others = null;
      if (!mounted || _last.value == null) return;
      if (gone) {
        _way.forward().whenComplete(_forget);
      } else {
        _way.value = 1;
        _forget();
      }
    });
  }

  ui.Image? _take() {
    final box = _plate.currentContext?.findRenderObject();
    final sharp = math.min(MediaQuery.devicePixelRatioOf(context), 2.0);
    return box is _PlateBox ? box.take(sharp) : null;
  }

  void _forget() {
    final image = _last.value;
    _last.value = null;
    image?.dispose();
  }

  @override
  void activate() {
    super.activate();
    _leaving = false;
  }

  @override
  void deactivate() {
    _leaving = true;
    super.deactivate();
  }

  @override
  void dispose() {
    _in.dispose();
    _way.dispose();
    _last.value?.dispose();
    _last.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ground = widget.ground;
    final page = _Scope(state: this, child: widget.child);
    return CustomPaint(
      foregroundPainter: _LastPainter(this),
      child: ground == null
          ? FadeTransition(
              opacity: _in, child: _Plate(key: _plate, child: page))
          : _Plate(
              key: _plate,
              // Material, so a tap on a row still shows on it.
              child: Material(color: ground, child: page),
            ),
    );
  }
}

class _Scope extends InheritedWidget {
  const _Scope({required this.state, required super.child});

  final SkeletonRevealState state;

  @override
  bool updateShouldNotify(_Scope old) => false;
}

/// What the page looked like in the last frame.
class _Plate extends SingleChildRenderObjectWidget {
  const _Plate({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _PlateBox();
}

class _PlateBox extends RenderRepaintBoundary {
  /// Asked while the next frame is being built, when the last one still stands.
  ui.Image? take(double sharp) {
    final layer = this.layer;
    if (layer is! OffsetLayer || !hasSize || size.isEmpty) return null;
    try {
      return layer.toImageSync(Offset.zero & size, pixelRatio: sharp);
    } catch (error) {
      // Never worth a broken page.
      debugPrint('Skeleton: $error');
      return null;
    }
  }
}

class _LastPainter extends CustomPainter {
  _LastPainter(this.reveal)
      : super(repaint: Listenable.merge([reveal._in, reveal._last]));

  final SkeletonRevealState reveal;

  @override
  void paint(Canvas canvas, Size size) {
    final image = reveal._last.value;
    final t = reveal._in.value;
    if (image == null || t == 1) return;
    if (reveal._others?.isNotEmpty ?? false) return;
    final ratio = math.min(
      MediaQuery.devicePixelRatioOf(reveal.context),
      2.0,
    );
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(0, 0, 0, 1 - t);
    if (t > 0) {
      paint.imageFilter = ui.ImageFilter.blur(
        sigmaX: 2 * t,
        sigmaY: 2 * t,
        tileMode: TileMode.clamp,
      );
    }
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(0, 0, image.width / ratio, image.height / ratio),
        paint,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_LastPainter old) => old.reveal != reveal;
}
