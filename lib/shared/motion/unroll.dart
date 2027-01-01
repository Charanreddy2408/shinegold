import 'package:flutter/widgets.dart';

import '../../core/theme/app_motion.dart';

/// Paper that comes off the roll: it slides out from under its top edge, the
/// torn end first. Once, when it is new.
class Unroll extends StatelessWidget {
  const Unroll({super.key, required this.isNew, required this.child});

  final bool isNew;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isNew || AppMotion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.reveal,
      curve: AppMotion.easeOut,
      builder: (_, out, child) => ClipRect(
        // The shadow at the sides is not cut off.
        clipper: const _Sides(),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: out,
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class _Sides extends CustomClipper<Rect> {
  const _Sides();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-16, 0, size.width + 16, size.height + 16);

  @override
  bool shouldReclip(_Sides old) => false;
}
