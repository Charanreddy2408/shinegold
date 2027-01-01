import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';

/// What the microphone heard lately, each from 0 for silence to 1 for loud.
class Loudness extends ChangeNotifier {
  static const _kept = 120;

  /// Quieter than this, in decibels, is a silent field.
  static const _silence = -50.0;

  final heard = <double>[];

  void hear(double decibels) {
    final level = decibels.isFinite ? 1 - decibels / _silence : 0.0;
    heard.add(level.clamp(0.0, 1.0));
    if (heard.length > _kept) heard.removeAt(0);
    notifyListeners();
  }

  void clear() {
    heard.clear();
    notifyListeners();
  }
}

/// The voice as it is being recorded: a bar for every moment, the newest on the
/// right. Flat bars while somebody speaks mean the microphone is covered.
class VoiceWave extends StatefulWidget {
  const VoiceWave({super.key, required this.loudness});

  final Loudness loudness;

  /// How often there is a new bar.
  static const beat = Duration(milliseconds: 100);

  @override
  State<VoiceWave> createState() => _VoiceWaveState();
}

class _VoiceWaveState extends State<VoiceWave>
    with SingleTickerProviderStateMixin {
  /// From one bar to the next, so the row glides instead of hopping.
  late final AnimationController _step;

  @override
  void initState() {
    super.initState();
    _step = AnimationController(
      vsync: this,
      duration: VoiceWave.beat,
      value: 1,
    );
    widget.loudness.addListener(_next);
  }

  @override
  void didUpdateWidget(VoiceWave old) {
    super.didUpdateWidget(old);
    if (old.loudness == widget.loudness) return;
    old.loudness.removeListener(_next);
    widget.loudness.addListener(_next);
  }

  @override
  void dispose() {
    widget.loudness.removeListener(_next);
    _step.dispose();
    super.dispose();
  }

  void _next() {
    if (!AppMotion.reduced(context)) _step.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: const Size(double.infinity, 48),
            painter: _WavePainter(widget.loudness, _step),
          ),
        ),
      );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.loudness, this.step)
      : super(repaint: Listenable.merge([loudness, step]));

  final Loudness loudness;
  final Animation<double> step;

  static const _bar = 4.0, _gap = 3.0, _least = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final paint = Paint();
    final heard = loudness.heard;
    final room = (size.width / (_bar + _gap)).ceil() + 1;
    for (var back = 0; back < room; back++) {
      final level = back < heard.length ? heard[heard.length - 1 - back] : 0.0;
      // The newest bar grows up as it comes in.
      final grown = back == 0 ? level * step.value : level;
      final height = math.max(_least, grown * size.height);
      final right = size.width - (back + step.value - 1) * (_bar + _gap);
      paint.color = back < heard.length ? AppColors.leaf : AppColors.hairline;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            right - _bar,
            (size.height - height) / 2,
            _bar,
            height,
          ),
          const Radius.circular(_bar / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.loudness != loudness;
}
