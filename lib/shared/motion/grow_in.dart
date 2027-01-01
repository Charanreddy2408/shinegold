import 'package:flutter/widgets.dart';

import '../../core/theme/app_motion.dart';
import 'springy.dart';

/// A row that has just been added: it opens up and pushes the others down, so
/// the eye sees where it went. Rows that were there already stand still.
class GrowIn extends StatelessWidget {
  const GrowIn({super.key, required this.isNew, required this.child});

  final bool isNew;
  final Widget child;

  @override
  Widget build(BuildContext context) => Springy(
        to: 1,
        from: isNew ? 0 : null,
        spring: AppSprings.panel,
        builder: (_, open, child) {
          final part = open.clamp(0.0, 1.0);
          if (part == 1) return child!;
          return ClipRect(
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: part,
              child: Opacity(opacity: part, child: child),
            ),
          );
        },
        child: child,
      );
}
