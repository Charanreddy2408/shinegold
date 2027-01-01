import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/media_url.dart';
import 'corners.dart';

/// A photo from the server: decoded at the size it is shown. Until it fades in
/// there is a field out of focus in its place.
class ShineImage extends StatelessWidget {
  const ShineImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.radius,
    this.fit = BoxFit.cover,
    this.semanticLabel,
    this.placeholder,
  });

  final String url;
  final double? width;
  final double? height;

  /// Fits the card it stands in when left out.
  final double? radius;
  final BoxFit fit;
  final String? semanticLabel;

  /// Shown until the photo arrives, and in its place when it cannot.
  final Widget? placeholder;

  static const outOfFocus = LinearGradient(
    begin: Alignment(-0.3, -1),
    end: Alignment(0.3, 1),
    colors: [
      Color(0xFFDDEFB8),
      Color(0xFFF6F6CF),
      Color(0xFFCFE59A),
      Color(0xFFA9CF6A),
    ],
    stops: [0, 0.4, 0.6, 1],
  );

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    return Semantics(
      image: true,
      label: semanticLabel,
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(
          radius ?? Corners.of(context, AppSpacing.radiusMd),
        ),
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: outOfFocus),
          child: SizedBox(
            width: width,
            height: height,
            child: LayoutBuilder(
              builder: (context, box) {
                final ratio = MediaQuery.devicePixelRatioOf(context);
                final shown = box.maxWidth.isFinite ? box.maxWidth : 400.0;
                return CachedNetworkImage(
                  imageUrl: resolveMediaUrl(url),
                  fit: fit,
                  width: width ?? box.maxWidth,
                  height: height,
                  memCacheWidth: (shown * ratio).round(),
                  fadeInDuration: still ? Duration.zero : AppMotion.quick,
                  fadeOutDuration: Duration.zero,
                  placeholder: (_, __) =>
                      placeholder ?? const SizedBox.expand(),
                  errorWidget: (_, __, ___) =>
                      placeholder ??
                      const Center(
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          color: AppColors.textMuted,
                        ),
                      ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
