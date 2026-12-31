import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/utils/l10n_ext.dart';

/// Where the farmer signs with a finger. The page does not scroll away under
/// it, and a line follows the finger at once.
class SignaturePad extends StatefulWidget {
  const SignaturePad({
    super.key,
    required this.name,
    required this.initial,
    required this.onChanged,
  });

  final String name;
  final Signature? initial;

  /// Null while there is too little to count as a name.
  final ValueChanged<Signature?> onChanged;

  @override
  State<SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<SignaturePad> {
  final _box = GlobalKey();
  late final _ink = ValueNotifier<List<List<Offset>>>(
    [for (final stroke in widget.initial?.strokes ?? const []) stroke],
  );

  @override
  void dispose() {
    _ink.dispose();
    super.dispose();
  }

  Offset _share(Offset at) {
    final size = _box.currentContext!.size!;
    return Offset(
      (at.dx / size.width).clamp(0, 1),
      (at.dy / size.height).clamp(0, 1),
    );
  }

  void _start(DragStartDetails d) => _ink.value = [
        ..._ink.value,
        [_share(d.localPosition)]
      ];

  void _move(DragUpdateDetails d) {
    _ink.value.last.add(_share(d.localPosition));
    _ink.value = [..._ink.value];
  }

  void _tell() {
    final signed = Signature(_ink.value);
    widget.onChanged(signed.isEnough ? signed : null);
  }

  void _clear() {
    _ink.value = [];
    _tell();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: l10n.signHere(widget.name),
          child: RawGestureDetector(
            gestures: {
              _Finger: GestureRecognizerFactoryWithHandlers<_Finger>(
                _Finger.new,
                (finger) => finger
                  ..onStart = _start
                  ..onUpdate = _move
                  ..onEnd = (_) => _tell(),
              ),
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: AppColors.field),
              ),
              child: SizedBox(
                key: _box,
                height: 148,
                child: ValueListenableBuilder(
                  valueListenable: _ink,
                  builder: (_, ink, __) => CustomPaint(
                    painter: InkPainter(ink),
                    child: Align(
                      alignment: const Alignment(0, 0.72),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Divider(color: AppColors.field),
                            Text(
                              ink.isEmpty
                                  ? l10n.signHere(widget.name)
                                  : widget.name,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _ink,
          builder: (_, ink, __) => Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: ink.isEmpty ? null : _clear,
              icon: const Padding(
                padding: EdgeInsets.only(top: 3),
                child: Icon(Icons.refresh_rounded, size: 20),
              ),
              label: Text(l10n.signAgain),
            ),
          ),
        ),
      ],
    );
  }
}

/// Takes the finger from the first touch, before the page thinks of scrolling.
class _Finger extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

/// Ink that bends through the points instead of breaking at them.
class InkPainter extends CustomPainter {
  const InkPainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = const Color(0xFF1D3F8F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.height * 0.022).clamp(1.6, 3.4)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset at(Offset p) => Offset(p.dx * size.width, p.dy * size.height);
    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final path = Path()..moveTo(at(stroke.first).dx, at(stroke.first).dy);
      for (var i = 1; i < stroke.length; i++) {
        final a = at(stroke[i - 1]), b = at(stroke[i]);
        final middle = Offset.lerp(a, b, 0.5)!;
        path.quadraticBezierTo(a.dx, a.dy, middle.dx, middle.dy);
      }
      final last = at(stroke.last);
      canvas.drawPath(path..lineTo(last.dx, last.dy), ink);
    }
  }

  @override
  bool shouldRepaint(InkPainter old) => old.strokes != strokes;
}
