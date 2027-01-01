import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'shine_logo.dart';

/// A slip of paper torn off a roll: the logo, what it is, and lines of words
/// with their figures. A weighing and a bill look the same on every phone.
class PaperSlip extends StatelessWidget {
  const PaperSlip({
    super.key,
    required this.title,
    required this.line,
    required this.children,
  });

  final String title;

  /// Its number and when it was written.
  final String line;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PhysicalShape(
      clipper: const _TornEdge(),
      color: AppColors.surfaceCard,
      elevation: 3,
      shadowColor: const Color(0x66084526),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xxl,
          AppSpacing.lg,
          AppSpacing.xxxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: AppSpacing.lg,
              children: [
                const ShineLogo(size: 48),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleMedium),
                      Text(line, style: text.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SlipDashes(),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// A word and its figure.
class SlipLine extends StatelessWidget {
  const SlipLine(this.name, this.value, {super.key, this.strong = false});

  final String name;
  final String value;

  /// The one that matters most.
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: AppSpacing.lg,
          children: [
            Expanded(
              child: Text(
                name,
                style: strong ? text.titleMedium : text.bodyMedium,
              ),
            ),
            Text(value, style: strong ? text.titleLarge : text.titleSmall),
          ],
        ),
      ),
    );
  }
}

/// Where the paper is meant to be torn or read on.
class SlipDashes extends StatelessWidget {
  const SlipDashes({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: SizedBox(
          height: 1.5,
          width: double.infinity,
          child: CustomPaint(painter: _DashPainter()),
        ),
      );
}

class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final dash = Paint()
      ..color = AppColors.field
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;
    for (var x = 2.0; x < size.width; x += 10) {
      canvas.drawLine(
          Offset(x, 0), Offset(math.min(x + 4, size.width), 0), dash);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

/// Round corners on top; at the bottom the edge the tear left.
class _TornEdge extends CustomClipper<Path> {
  const _TornEdge();

  @override
  Path getClip(Size size) {
    const corner = Radius.circular(AppSpacing.radiusMd), deep = 7.0;
    final teeth = math.max(8, (size.width / 14).round());
    final each = size.width / teeth;
    final path = Path()
      ..moveTo(0, corner.y)
      ..arcToPoint(Offset(corner.x, 0), radius: corner)
      ..lineTo(size.width - corner.x, 0)
      ..arcToPoint(Offset(size.width, corner.y), radius: corner)
      ..lineTo(size.width, size.height - deep);
    for (var i = teeth; i > 0; i--) {
      path
        ..lineTo(each * (i - 0.5), size.height)
        ..lineTo(each * (i - 1), size.height - deep);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornEdge old) => false;
}
