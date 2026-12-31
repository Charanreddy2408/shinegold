import 'package:flutter/material.dart';

import '../../core/assets/app_assets.dart';

/// The logo, for white or canvas backgrounds only.
///
/// The picture file has uneven empty space around the mark. This cuts it away,
/// so [size] is the size you see and the mark lines up with what is next to it.
class ShineLogo extends StatelessWidget {
  const ShineLogo({super.key, this.size = 120});

  final double size;

  /// Where the mark sits in the 1024 x 768 picture.
  static const _mark = Rect.fromLTWH(262, 106, 648, 648);

  @override
  Widget build(BuildContext context) {
    final scale = size / _mark.width;
    final width = 1024 * scale;
    return Semantics(
      image: true,
      label: 'Shine Gold',
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -_mark.left * scale,
              top: -_mark.top * scale,
              width: width,
              height: 768 * scale,
              child: Image.asset(
                AppAssets.logo,
                filterQuality: FilterQuality.medium,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
