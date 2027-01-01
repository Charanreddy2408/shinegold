import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';

/// Words that are cleared from a field sink, blur and go, each leaving a glow
/// of sunlight on the edge below it, while the [hint] comes back from above.
///
/// It sees by itself when [controller] is emptied, by the cross in the field or
/// by a button anywhere else. Taking back the last letter is only typing. A new
/// letter ends it at once. Reduced motion has none of it.
///
/// The timing is that of transitions.dev.
class Dissolve extends StatefulWidget {
  const Dissolve({
    super.key,
    required this.controller,
    required this.hint,
    required this.hintStyle,
    required this.builder,
  });

  final TextEditingController controller;
  final String hint;
  final TextStyle? hintStyle;

  /// Builds the field. While [dissolving] its own hint must not show.
  final Widget Function(BuildContext context, bool dissolving) builder;

  @override
  State<Dissolve> createState() => _DissolveState();
}

class _DissolveState extends State<Dissolve>
    with SingleTickerProviderStateMixin {
  late final _way = AnimationController(
    vsync: this,
    duration: AppMotion.afterglow,
  );

  /// Kept here, because the field is already empty when it says so.
  String _typed = '';
  _Gone? _gone;

  /// The hint is on its way, until the glow goes on alone.
  bool _dissolving = false;

  static final _share =
      AppMotion.dissolve.inMilliseconds / AppMotion.afterglow.inMilliseconds;

  @override
  void initState() {
    super.initState();
    _typed = widget.controller.text;
    widget.controller.addListener(_onText);
    _way.addListener(_onWay);
  }

  @override
  void didUpdateWidget(Dissolve old) {
    super.didUpdateWidget(old);
    if (old.controller == widget.controller) return;
    old.controller.removeListener(_onText);
    widget.controller.addListener(_onText);
    _typed = widget.controller.text;
  }

  void _onText() {
    final was = _typed, now = widget.controller.text;
    _typed = now;
    if (now.isNotEmpty) {
      if (_way.isAnimating) _end();
    } else if (was.length > 1 && !AppMotion.reduced(context)) {
      _start(was);
    }
  }

  void _start(String words) {
    final editable = _editable(context);
    final box = context.findRenderObject();
    if (editable == null || !editable.hasSize || box is! RenderBox) return;
    _gone?.dispose();
    _gone = _Gone(
      words: words,
      editable: editable,
      area: editable.localToGlobal(Offset.zero, ancestor: box) & editable.size,
      hint: widget.hint,
      hintStyle: widget.hintStyle,
      room: box.size.width,
    );
    _dissolving = true;
    _way.forward(from: 0);
    _rebuild();
  }

  void _onWay() {
    if (_way.isCompleted) {
      _end();
    } else if (_dissolving && _way.value >= _share) {
      setState(() => _dissolving = false);
    }
  }

  void _end() {
    _way.stop();
    _dissolving = false;
    _gone?.dispose();
    _gone = null;
    _rebuild();
  }

  /// A page may empty the field while it is being built.
  void _rebuild() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  static RenderEditable? _editable(BuildContext context) {
    RenderEditable? found;
    void look(Element element) {
      if (found != null) return;
      if (element is RenderObjectElement &&
          element.renderObject is RenderEditable) {
        found = element.renderObject as RenderEditable;
      } else {
        element.visitChildren(look);
      }
    }

    (context as Element).visitChildren(look);
    return found;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onText);
    _way.dispose();
    _gone?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _DissolvePainter(_way, _gone),
        child: widget.builder(context, _dissolving),
      );
}

/// The words as they stood in the field, and the hint as it will stand.
class _Gone {
  _Gone({
    required String words,
    required RenderEditable editable,
    required this.area,
    required String hint,
    required TextStyle? hintStyle,
    required double room,
  })  : scrolled = editable.offset.pixels,
        text = TextPainter(
          text: TextSpan(text: words, style: editable.text?.style),
          textDirection: editable.textDirection,
          textScaler: editable.textScaler,
          maxLines: 1,
        )..layout(),
        hint = TextPainter(
          text: TextSpan(text: hint, style: hintStyle),
          textDirection: editable.textDirection,
          textScaler: editable.textScaler,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: math.max(0, room - area.left - AppSpacing.lg)) {
    boxes = [
      for (final word in RegExp(r'\S+').allMatches(words))
        for (final box in text.getBoxesForSelection(
          TextSelection(baseOffset: word.start, extentOffset: word.end),
        ))
          box.toRect(),
    ];
  }

  final Rect area;
  final double scrolled;
  final TextPainter text;
  final TextPainter hint;
  late final List<Rect> boxes;

  void dispose() {
    text.dispose();
    hint.dispose();
  }
}

class _DissolvePainter extends CustomPainter {
  _DissolvePainter(this.way, this.gone) : super(repaint: way);

  final Animation<double> way;
  final _Gone? gone;

  static const _far = 12.0;
  static const _blur = 2.0;

  /// The glow lights up fast and dies down slowly.
  static const _delay = 0.05;
  static const _peak = 0.15;

  static final _light = Paint()
    ..shader = const RadialGradient(
      colors: [AppColors.sunDeep, Color(0x80FDBB12), Color(0x00FDBB12)],
      stops: [0, 0.4, 1],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));

  @override
  void paint(Canvas canvas, Size size) {
    final gone = this.gone;
    if (gone == null) return;
    final area = gone.area;
    final t = AppMotion.easeOut
        .transform((way.value / _DissolveState._share).clamp(0.0, 1.0));
    canvas
      ..save()
      ..clipRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(AppSpacing.radiusMd),
        ),
      );
    _glow(canvas, size, gone);
    canvas.clipRect(
      Rect.fromLTRB(area.left, 0, size.width - AppSpacing.lg, size.height),
    );
    if (t < 1) {
      final base =
          gone.text.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      final low = base -
          gone.hint.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      _blurred(canvas, size, 1 - t, _blur * t, () {
        gone.text.paint(
          canvas,
          area.topLeft.translate(-gone.scrolled, _far * t),
        );
      });
      _blurred(canvas, size, t, _blur * (1 - t), () {
        gone.hint.paint(
          canvas,
          area.topLeft.translate(0, low - _far * (1 - t)),
        );
      });
    }
    canvas.restore();
  }

  void _blurred(
    Canvas canvas,
    Size size,
    double shown,
    double blur,
    VoidCallback draw,
  ) {
    final paint = Paint()..color = Color.fromRGBO(0, 0, 0, shown);
    if (blur > 0.05) {
      paint.imageFilter = ui.ImageFilter.blur(
        sigmaX: blur,
        sigmaY: blur,
        tileMode: TileMode.decal,
      );
    }
    canvas.saveLayer(Offset.zero & size, paint);
    draw();
    canvas.restore();
  }

  void _glow(Canvas canvas, Size size, _Gone gone) {
    final at = ((way.value - _delay) / (1 - _delay)).clamp(0.0, 1.0);
    final bright = at < _peak ? at / _peak : 1 - (at - _peak) / (1 - _peak);
    if (bright <= 0) return;
    for (final word in gone.boxes) {
      final x = gone.area.left + word.center.dx - gone.scrolled;
      if (x < gone.area.left || x > gone.area.right) continue;
      final half = math.max(word.width * 0.45, 8) * 1.5;
      for (final (aside, wide, high, alpha) in const [
        (0.0, 0.8, 14.0, 0.9),
        (0.45, 0.55, 10.0, 0.6),
        (-0.4, 0.65, 9.0, 0.6),
      ]) {
        canvas
          ..save()
          ..translate(x + half * aside, size.height)
          ..scale(half * wide, high)
          ..drawCircle(
            Offset.zero,
            1,
            _light..color = Colors.white.withValues(alpha: alpha * bright),
          )
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(_DissolvePainter old) => old.gone != gone;
}
