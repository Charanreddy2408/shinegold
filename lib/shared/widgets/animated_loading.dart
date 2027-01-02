import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../motion/skeleton_reveal.dart';
import '../utils/l10n_ext.dart';
import 'corners.dart';

/// Loading state: grey shapes the size of the real content, breathing slowly.
///
/// Only the shapes repaint, so it stays cheap on a slow phone. With reduced
/// motion they hold still. In a [SkeletonReveal] they melt into the content.
class ShineShimmer extends StatefulWidget {
  const ShineShimmer({super.key, required this.child});

  final Widget child;

  @override
  State<ShineShimmer> createState() => _ShineShimmerState();
}

class _ShineShimmerState extends State<ShineShimmer>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = SkeletonReveal.of(context)?..add(this);
    if (AppMotion.reduced(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  SkeletonRevealState? _page;

  @override
  void deactivate() {
    _page?.remove(this);
    super.deactivate();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: context.l10n.loading,
        child: ExcludeSemantics(
          child: _Pulse(animation: _pulse, child: widget.child),
        ),
      );
}

class _Pulse extends InheritedWidget {
  const _Pulse({required this.animation, required super.child});

  final Animation<double> animation;

  static Animation<double> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Pulse>()?.animation ??
      kAlwaysDismissedAnimation;

  @override
  bool updateShouldNotify(_Pulse old) => animation != old.animation;
}

/// One grey shape inside a [ShineShimmer].
class SkeletonBone extends StatelessWidget {
  const SkeletonBone({
    super.key,
    this.height = 16,
    this.width,
    this.radius = AppSpacing.radiusSm,
  });

  /// Where a mark or a photo will be: its corners fit the card like theirs.
  const SkeletonBone.mark(double size, {super.key})
      : height = size,
        width = size,
        radius = null;

  final double height;

  /// As wide as there is room when left out.
  final double? width;
  final double? radius;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: width,
        child: CustomPaint(
          // Without a size of its own it is 0 wide in a column, and the page
          // stays empty while it loads.
          size: Size.infinite,
          painter: _BonePainter(
            _Pulse.of(context),
            radius ?? Corners.of(context, AppSpacing.radiusMd),
          ),
        ),
      );
}

/// A bone that takes exactly the room one line of text would, at any text size
/// and in any language.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({super.key, required this.style, required this.width});

  final TextStyle? style;
  final double width;

  @override
  Widget build(BuildContext context) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          Visibility.maintain(visible: false, child: Text(' ', style: style)),
          SkeletonBone(
            width: width,
            height: MediaQuery.textScalerOf(context)
                .scale((style?.fontSize ?? 15) * 0.8),
          ),
        ],
      );
}

class _BonePainter extends CustomPainter {
  _BonePainter(this.pulse, this.radius) : super(repaint: pulse);

  final Animation<double> pulse;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      Paint()
        ..color = Color.lerp(
          AppColors.hairline,
          AppColors.hairline.withValues(alpha: 0.5),
          Curves.easeInOut.transform(pulse.value),
        )!,
    );
  }

  @override
  bool shouldRepaint(_BonePainter old) =>
      old.pulse != pulse || old.radius != radius;
}

/// Thin line shown while refreshing. Its height is always reserved, so the
/// content below never moves.
class SoftRefreshBar extends StatelessWidget {
  const SoftRefreshBar({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 4,
        child: visible ? const LinearProgressIndicator(minHeight: 4) : null,
      );
}

/// Timer-driven notice for operations that can legitimately take a while
/// (PDF export, offline sync, a cold-starting backend). Callers just flip
/// [active] on their existing loading bool — once it's stayed true past
/// [threshold] this swaps in reassuring copy instead of leaving the user
/// staring at a spinner that looks stuck.
class SlowOperationNotice extends StatefulWidget {
  const SlowOperationNotice({
    super.key,
    required this.active,
    this.threshold = const Duration(seconds: 5),
    this.message,
    this.icon = Icons.hourglass_top_rounded,
    this.padding = const EdgeInsets.only(top: AppSpacing.sm),
  });

  final bool active;
  final Duration threshold;
  final String? message;
  final IconData icon;

  /// Only there together with the notice.
  final EdgeInsets padding;

  @override
  State<SlowOperationNotice> createState() => _SlowOperationNoticeState();
}

class _SlowOperationNoticeState extends State<SlowOperationNotice> {
  Timer? _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _arm();
  }

  @override
  void didUpdateWidget(covariant SlowOperationNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _arm();
    } else if (!widget.active && oldWidget.active) {
      _timer?.cancel();
      if (_slow) setState(() => _slow = false);
    }
  }

  void _arm() {
    _timer?.cancel();
    _slow = false;
    _timer = Timer(widget.threshold, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.quick,
      child: _slow
          ? Padding(
              key: const ValueKey('slow'),
              padding: widget.padding,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(widget.icon, size: 16, color: AppColors.textMuted),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      widget.message ?? context.l10n.mayTakeAFewMinutes,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(key: ValueKey('idle')),
    );
  }
}
