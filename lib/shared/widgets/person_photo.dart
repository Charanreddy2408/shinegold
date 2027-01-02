import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import '../utils/media_url.dart';
import 'user_avatar.dart';

/// A person's round photo that can be looked at. A tap makes it grow out of its
/// place until it fills the screen, and closing brings it back there. Initials
/// are only letters, so they do nothing.
class PersonPhoto extends StatefulWidget {
  const PersonPhoto({
    super.key,
    required this.name,
    required this.photoUrl,
    required this.radius,
    this.onChange,
  });

  final String name;
  final String? photoUrl;
  final double radius;

  /// On your own photo: offered under the large one too.
  final VoidCallback? onChange;

  static bool canOpen(String? url) => url != null && url.trim().isNotEmpty;

  @override
  State<PersonPhoto> createState() => _PersonPhotoState();
}

class _PersonPhotoState extends State<PersonPhoto> {
  /// Its place is empty while the photo is out of it.
  bool _out = false;

  /// Where the small photo is now. Asked again on the way back, because the
  /// phone may have been turned.
  Rect? _place() {
    final box = mounted ? context.findRenderObject() : null;
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _open() async {
    final url = resolveMediaUrl(widget.photoUrl!);
    final page = _LargePhoto(
      url: url,
      // The very picture that is on the screen, so there is no empty moment.
      small: ResizeImage.resizeIfNeeded(
        (widget.radius * 2 * MediaQuery.devicePixelRatioOf(context)).round(),
        null,
        CachedNetworkImageProvider(url),
      ),
      name: widget.name,
      place: _place,
      onChange: widget.onChange,
    );
    final route = _PhotoRoute(page);
    setState(() => _out = true);
    unawaited(Navigator.of(context, rootNavigator: true).push(route));
    await route.completed;
    if (mounted) setState(() => _out = false);
  }

  @override
  Widget build(BuildContext context) {
    final photo = UserAvatar(
      name: widget.name,
      photoUrl: widget.photoUrl,
      radius: widget.radius,
    );
    if (!PersonPhoto.canOpen(widget.photoUrl)) return photo;
    return Semantics(
      button: true,
      label: context.l10n.photoOf(widget.name),
      excludeSemantics: true,
      onTap: _open,
      child: GestureDetector(
        onTap: _open,
        child: Opacity(opacity: _out ? 0 : 1, child: photo),
      ),
    );
  }
}

/// Not a page: the first frame of a page is kept back to look for pictures that
/// fly, and the photo would be gone for that moment.
class _PhotoRoute extends PopupRoute<void> {
  _PhotoRoute(this.page);

  final Widget page;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => AppMotion.sheet;

  @override
  Duration get reverseTransitionDuration => AppMotion.quick;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) =>
      page;
}

class _LargePhoto extends StatefulWidget {
  const _LargePhoto({
    required this.url,
    required this.small,
    required this.name,
    required this.place,
    required this.onChange,
  });

  final String url;
  final ImageProvider small;
  final String name;
  final Rect? Function() place;
  final VoidCallback? onChange;

  @override
  State<_LargePhoto> createState() => _LargePhotoState();
}

class _LargePhotoState extends State<_LargePhoto>
    with SingleTickerProviderStateMixin {
  final _view = TransformationController();
  bool _zoomed = false;

  /// How far the photo has been pulled down, in pixels.
  late final _pull = AnimationController.unbounded(vsync: this);

  /// Width to height. Square until the picture says so.
  double _shape = 1;
  ImageStream? _stream;
  late final _listener = ImageStreamListener(
    (image, _) {
      final shape = image.image.width / image.image.height;
      image.dispose();
      if (mounted && shape != _shape) setState(() => _shape = shape);
    },
    onError: (_, __) {},
  );

  @override
  void initState() {
    super.initState();
    _view.addListener(() {
      final zoomed = _view.value.getMaxScaleOnAxis() > 1.01;
      if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = widget.small.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _view.dispose();
    _pull.dispose();
    super.dispose();
  }

  void _close() {
    // Twice, such as two quick taps, would close the page behind it too.
    if (ModalRoute.of(context)!.isCurrent) Navigator.of(context).pop();
  }

  void _release(double velocity) {
    final far = _pull.value > MediaQuery.sizeOf(context).height * 0.15;
    // A flick back up always means "stay".
    if (velocity > 700 || (far && velocity > -200)) {
      _close();
    } else {
      unawaited(
        _pull.animateTo(
          0,
          duration: AppMotion.quick,
          curve: AppMotion.easeOut,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final way = ModalRoute.of(context)!.animation!;
    return AnimatedBuilder(
      animation: Listenable.merge([way, _pull]),
      child: _picture(),
      builder: (context, picture) {
        final screen = MediaQuery.sizeOf(context);
        final still = AppMotion.reduced(context);
        final open = (way.status == AnimationStatus.reverse
                ? AppMotion.easeOut.flipped
                : AppMotion.easeOut)
            .transform(way.value);
        final pulled = (_pull.value / screen.height).clamp(0.0, 1.0);
        final size = applyBoxFit(
          BoxFit.contain,
          Size(_shape, 1),
          screen,
        ).destination;
        // It follows the finger and shrinks a little under it.
        final large = Rect.fromCenter(
          center: screen.center(Offset(0, _pull.value)),
          width: size.width * (1 - pulled * 0.4),
          height: size.height * (1 - pulled * 0.4),
        );
        final from = still ? null : widget.place();
        final rect = from == null ? large : Rect.lerp(from, large, open)!;
        final round =
            from == null ? 0.0 : lerpDouble(rect.shortestSide / 2, 0, open)!;
        final dark = open * (1 - pulled * 1.5).clamp(0.0, 1.0);
        return Material(
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: AppColors.ink.withValues(alpha: dark)),
              GestureDetector(
                key: const ValueKey('large photo'),
                behavior: HitTestBehavior.opaque,
                onTapUp: _zoomed
                    ? null
                    : (d) {
                        if (!rect.contains(d.localPosition)) _close();
                      },
                onVerticalDragUpdate: _zoomed
                    ? null
                    : (d) =>
                        _pull.value = math.max(0, _pull.value + d.delta.dy),
                onVerticalDragEnd: _zoomed
                    ? null
                    : (d) => _release(d.velocity.pixelsPerSecond.dy),
                onVerticalDragCancel: _zoomed ? null : () => _release(0),
                child: InteractiveViewer(
                  transformationController: _view,
                  minScale: 1,
                  maxScale: 4,
                  panEnabled: _zoomed,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Positioned.fromRect(
                        rect: rect,
                        child: Opacity(
                          opacity: from == null ? open : 1,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(round),
                            child: picture,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _bar(_zoomed ? 0 : dark),
            ],
          ),
        );
      },
    );
  }

  Widget _picture() => Semantics(
        image: true,
        label: context.l10n.photoOf(widget.name),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(
              image: widget.small,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
            CachedNetworkImage(
              imageUrl: widget.url,
              fit: BoxFit.cover,
              // Sharp when looked at closer, without the camera's full size.
              memCacheWidth: (MediaQuery.sizeOf(context).width *
                      MediaQuery.devicePixelRatioOf(context) *
                      2)
                  .round(),
              fadeInDuration:
                  AppMotion.reduced(context) ? Duration.zero : AppMotion.quick,
              fadeOutDuration: Duration.zero,
              placeholder: (_, __) => const SizedBox.expand(),
              errorWidget: (_, __, ___) => const SizedBox.shrink(),
            ),
          ],
        ),
      );

  Widget _bar(double shown) {
    final text = Theme.of(context).textTheme;
    final change = widget.onChange;
    return IgnorePointer(
      ignoring: shown < 0.5,
      child: Opacity(
        opacity: shown,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    IconButton(
                      tooltip: context.l10n.close,
                      onPressed: _close,
                      icon: const Icon(Icons.close_rounded),
                      style: IconButton.styleFrom(
                        foregroundColor: AppColors.surfaceCard,
                        backgroundColor: AppColors.ink.withValues(alpha: 0.6),
                      ),
                    ),
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          widget.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleLarge
                              ?.copyWith(color: AppColors.surfaceCard),
                        ),
                      ),
                    ),
                  ],
                ),
                if (change != null)
                  TextButton.icon(
                    onPressed: () {
                      _close();
                      change();
                    },
                    icon: const Icon(Icons.photo_camera_rounded),
                    label: Text(context.l10n.changePhoto),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.surfaceCard,
                      backgroundColor: AppColors.ink.withValues(alpha: 0.6),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
