import 'dart:io' show File;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import '../utils/media_url.dart';
import 'shine_image.dart';

/// Photos in one row that scrolls sideways. Tapping one opens it large.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({super.key, required this.urls});

  static const _size = 120.0;

  final List<String> urls;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _size,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: urls.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, i) => Semantics(
          button: true,
          child: GestureDetector(
            onTap: () => showPhotoGallery(context, urls: urls, initialIndex: i),
            child: ShineImage(
              url: urls[i],
              width: _size,
              height: _size,
              semanticLabel: context.l10n.photoNumber(i + 1, urls.length),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens photos full screen. Swipe sideways for the next one, pinch to look
/// closer, pull down to close.
void showPhotoGallery(
  BuildContext context, {
  required List<String> urls,
  int initialIndex = 0,
}) {
  if (urls.isEmpty) return;
  Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: AppMotion.quick,
      reverseTransitionDuration: AppMotion.exit,
      pageBuilder: (_, __, ___) => _PhotoGallery(
        urls: urls,
        initialIndex: initialIndex.clamp(0, urls.length - 1),
      ),
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class _PhotoGallery extends StatefulWidget {
  const _PhotoGallery({required this.urls, required this.initialIndex});

  final List<String> urls;
  final int initialIndex;

  @override
  State<_PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<_PhotoGallery>
    with SingleTickerProviderStateMixin {
  late final _pages = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  bool _zoomed = false;

  /// How far the photo has been pulled down, in pixels.
  late final _pull = AnimationController.unbounded(vsync: this);

  @override
  void dispose() {
    _pages.dispose();
    _pull.dispose();
    super.dispose();
  }

  void _release(double velocity) {
    final far = _pull.value > MediaQuery.sizeOf(context).height * 0.2;
    // A flick back up always means "stay".
    if (velocity > 700 || (far && velocity > -200)) {
      Navigator.of(context).pop();
    } else {
      _pull.animateTo(0, duration: AppMotion.quick, curve: AppMotion.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.urls.length;
    final height = MediaQuery.sizeOf(context).height;
    return AnimatedBuilder(
      animation: _pull,
      builder: (context, page) => ColoredBox(
        color: AppColors.ink.withValues(
          alpha: (1 - _pull.value / height).clamp(0.4, 1),
        ),
        child: Transform.translate(
          offset: Offset(0, _pull.value),
          child: page,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onVerticalDragUpdate: _zoomed
                  ? null
                  : (d) => _pull.value =
                      (_pull.value + d.delta.dy).clamp(0.0, height),
              onVerticalDragEnd: _zoomed
                  ? null
                  : (d) => _release(d.velocity.pixelsPerSecond.dy),
              onVerticalDragCancel: _zoomed ? null : () => _release(0),
              child: PageView.builder(
                controller: _pages,
                // A closer look moves around the photo, not to the next one.
                physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                itemCount: count,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _Photo(
                  url: resolveMediaUrl(widget.urls[i]),
                  label: context.l10n.photoNumber(i + 1, count),
                  onZoom: (zoomed) {
                    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
                  },
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: IconButton(
                    tooltip: context.l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    style: IconButton.styleFrom(
                      foregroundColor: AppColors.surfaceCard,
                      backgroundColor: AppColors.ink.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ),
            if (count > 1)
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: ExcludeSemantics(
                      child: Text(
                        '${_index + 1} / $count',
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(color: AppColors.surfaceCard),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Photo extends StatefulWidget {
  const _Photo({
    required this.url,
    required this.label,
    required this.onZoom,
  });

  final String url;
  final String label;
  final ValueChanged<bool> onZoom;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  final _view = TransformationController();

  @override
  void initState() {
    super.initState();
    _view.addListener(
      () => widget.onZoom(_view.value.getMaxScaleOnAxis() > 1.01),
    );
  }

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final missing = Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        size: 40,
        color: AppColors.surfaceCard.withValues(alpha: 0.7),
      ),
    );
    return Semantics(
      image: true,
      label: widget.label,
      child: InteractiveViewer(
        transformationController: _view,
        minScale: 1,
        maxScale: 4,
        child: kIsWeb || isRemoteMediaUrl(widget.url)
            ? CachedNetworkImage(
                imageUrl: widget.url,
                fit: BoxFit.contain,
                // Sharp when looked at closer, without the camera's full size.
                memCacheWidth:
                    (size.width * MediaQuery.devicePixelRatioOf(context) * 2)
                        .round(),
                fadeInDuration: AppMotion.reduced(context)
                    ? Duration.zero
                    : AppMotion.quick,
                fadeOutDuration: Duration.zero,
                placeholder: (_, __) => const SizedBox.expand(),
                errorWidget: (_, __, ___) => missing,
              )
            : Image.file(
                File(widget.url),
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => missing,
              ),
      ),
    );
  }
}
