import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';

/// Loading state: grey shapes the size of the real content, breathing slowly.
///
/// Only the shapes repaint, so it stays cheap on a slow phone. With reduced
/// motion they hold still.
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
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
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

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: width,
        child: CustomPaint(painter: _BonePainter(_Pulse.of(context), radius)),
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
          AppColors.surfaceSunken,
          Curves.easeInOut.transform(pulse.value),
        )!,
    );
  }

  @override
  bool shouldRepaint(_BonePainter old) =>
      old.pulse != pulse || old.radius != radius;
}

/// Dashboard / home overview shimmer.
class DashboardLoadingSkeleton extends StatelessWidget {
  const DashboardLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShineShimmer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          SkeletonBone(height: 96, radius: AppSpacing.radiusLg),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: SkeletonBone(height: 78, radius: AppSpacing.radiusLg)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBone(height: 78, radius: AppSpacing.radiusLg)),
            ],
          ),
          SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: SkeletonBone(height: 78, radius: AppSpacing.radiusLg)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBone(height: 78, radius: AppSpacing.radiusLg)),
            ],
          ),
          SizedBox(height: 16),
          SkeletonBone(height: 18, width: 140, radius: AppSpacing.radiusSm),
          SizedBox(height: 10),
          SkeletonBone(height: 200, radius: AppSpacing.radiusLg),
          SizedBox(height: 16),
          SkeletonBone(height: 18, width: 120, radius: AppSpacing.radiusSm),
          SizedBox(height: 10),
          _CardSkeleton(),
          SizedBox(height: 10),
          _CardSkeleton(),
        ],
      ),
    );
  }
}

/// Generic list shimmer (farms, executives, visits, harvests).
class ListLoadingSkeleton extends StatelessWidget {
  const ListLoadingSkeleton({
    super.key,
    this.itemCount = 6,
    this.itemHeight = 96,
    this.showAvatar = true,
  });

  final int itemCount;
  final double itemHeight;
  final bool showAvatar;

  @override
  Widget build(BuildContext context) {
    return ShineShimmer(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => _CardSkeleton(
          height: itemHeight,
          showAvatar: showAvatar,
        ),
      ),
    );
  }
}

/// Detail screen shimmer (farm detail, profile sections).
class DetailLoadingSkeleton extends StatelessWidget {
  const DetailLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShineShimmer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          SkeletonBone(height: 180, radius: AppSpacing.radiusLg),
          SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: SkeletonBone(height: 64, radius: AppSpacing.radiusMd)),
              SizedBox(width: 10),
              Expanded(child: SkeletonBone(height: 64, radius: AppSpacing.radiusMd)),
            ],
          ),
          SizedBox(height: 14),
          SkeletonBone(height: 22, width: 160, radius: AppSpacing.radiusSm),
          SizedBox(height: 10),
          SkeletonBone(height: 88, radius: AppSpacing.radiusLg),
          SizedBox(height: 10),
          SkeletonBone(height: 88, radius: AppSpacing.radiusLg),
          SizedBox(height: 10),
          SkeletonBone(height: 88, radius: AppSpacing.radiusLg),
          SizedBox(height: 14),
          SkeletonBone(height: 48, radius: AppSpacing.radiusMd),
        ],
      ),
    );
  }
}

/// Profile / settings style shimmer.
class ProfileLoadingSkeleton extends StatelessWidget {
  const ProfileLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShineShimmer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          Center(
            child: SkeletonBone(height: 88, width: 88, radius: 44),
          ),
          SizedBox(height: 16),
          Center(child: SkeletonBone(height: 18, width: 160, radius: AppSpacing.radiusSm)),
          SizedBox(height: 8),
          Center(child: SkeletonBone(height: 14, width: 100, radius: AppSpacing.radiusSm)),
          SizedBox(height: 20),
          SkeletonBone(height: 72, radius: AppSpacing.radiusLg),
          SizedBox(height: 10),
          SkeletonBone(height: 72, radius: AppSpacing.radiusLg),
          SizedBox(height: 10),
          SkeletonBone(height: 72, radius: AppSpacing.radiusLg),
          SizedBox(height: 10),
          SkeletonBone(height: 120, radius: AppSpacing.radiusLg),
        ],
      ),
    );
  }
}

/// Thin line shown while refreshing. Its height is always reserved, so the
/// content below never moves.
class SoftRefreshBar extends StatelessWidget {
  const SoftRefreshBar({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 3,
        child: visible ? const LinearProgressIndicator(minHeight: 3) : null,
      );
}

class PulseLoader extends StatelessWidget {
  const PulseLoader({super.key, this.size = 32, this.color = AppColors.primary});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(strokeWidth: 2.5, color: color),
    );
  }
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
  });

  final bool active;
  final Duration threshold;
  final String? message;
  final IconData icon;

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
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(widget.icon, size: 14, color: AppColors.textMuted),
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

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton({
    this.height = 96,
    this.showAvatar = true,
  });

  final double height;
  final bool showAvatar;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(14),
      decoration: AppColors.cardDecoration(),
      child: Row(
        children: [
          if (showAvatar) ...[
            const SkeletonBone(height: 48, width: 48, radius: AppSpacing.radiusMd),
            const SizedBox(width: 12),
          ],
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SkeletonBone(height: 14, width: 160, radius: AppSpacing.radiusSm),
                SizedBox(height: 8),
                SkeletonBone(height: 12, width: 220, radius: AppSpacing.radiusSm),
                SizedBox(height: 8),
                SkeletonBone(height: 10, width: 100, radius: AppSpacing.radiusSm),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
