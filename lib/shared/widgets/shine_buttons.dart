import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../motion/morph_text.dart';
import 'icon_swap.dart';
import 'press_scale.dart';
import 'sun_loader.dart';
import 'corners.dart';

/// The main action, in gold. One per screen.
///
/// While [isLoading] it stays gold and the same size: light runs over it and
/// the logo's sun takes the place of the words.
class ShinePrimaryButton extends StatelessWidget {
  const ShinePrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.busyLabel,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  /// What the words turn into while it works, such as "Signing in…". Without
  /// it the sun stands in for them.
  final String? busyLabel;
  final IconData? icon;

  static const _flat = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.surfaceSunken,
      AppColors.surfaceSunken,
      AppColors.surfaceSunken,
    ],
  );

  @override
  Widget build(BuildContext context) {
    // Gold with its own light under it, also while it works. Only a button that
    // cannot be pressed is flat and grey, and it changes over, never jumps.
    final lit = isLoading || onPressed != null;
    final shape = AppTheme.shape(Corners.of(context, AppSpacing.radiusMd));
    return AnimatedContainer(
      duration: AppMotion.quick,
      width: double.infinity,
      decoration: ShapeDecoration(
        shape: shape,
        shadows: lit ? AppColors.sunShadow : const [],
      ),
      child: Semantics(
        liveRegion: isLoading,
        child: PressScale(
          builder: (_, states) => FilledButton(
            statesController: states,
            onPressed: isLoading ? null : onPressed,
            style: ButtonStyle(
              shape: WidgetStatePropertyAll(shape),
              foregroundColor: isLoading
                  ? const WidgetStatePropertyAll(AppColors.ink)
                  : null,
              // Always the same widgets, or whatever moves inside them would
              // start over each time the button changes.
              backgroundBuilder: (_, __, child) => AnimatedContainer(
                duration: AppMotion.quick,
                decoration: ShapeDecoration(
                  gradient: lit ? AppColors.sunGradient : _flat,
                  shape: shape,
                ),
                child: _Gleam(on: isLoading, shape: shape, child: child!),
              ),
            ),
            child: busyLabel == null
                ? _ButtonLabel(label: label, icon: icon, isLoading: isLoading)
                : _TurningLabel(
                    label: label,
                    busyLabel: busyLabel!,
                    isLoading: isLoading,
                  ),
          ),
        ),
      ),
    );
  }
}

class ShineSecondaryButton extends StatelessWidget {
  const ShineSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: PressScale(
        builder: (_, states) => OutlinedButton(
          statesController: states,
          onPressed: isLoading ? null : onPressed,
          // Working is not the same as switched off.
          style: ButtonStyle(
            shape: WidgetStatePropertyAll(
              AppTheme.shape(Corners.of(context, AppSpacing.radiusMd)),
            ),
            foregroundColor:
                isLoading ? const WidgetStatePropertyAll(AppColors.leaf) : null,
            backgroundColor: isLoading
                ? const WidgetStatePropertyAll(AppColors.surfaceCard)
                : null,
          ),
          child: _ButtonLabel(label: label, icon: icon, isLoading: isLoading),
        ),
      ),
    );
  }
}

/// Light passing over the gold while it works. It runs out at the edge, never
/// in the middle.
class _Gleam extends StatefulWidget {
  const _Gleam({required this.on, required this.shape, required this.child});

  final bool on;
  final ShapeBorder shape;
  final Widget child;

  @override
  State<_Gleam> createState() => _GleamState();
}

class _GleamState extends State<_Gleam> with SingleTickerProviderStateMixin {
  late final _pass = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _settle();
  }

  @override
  void didUpdateWidget(_Gleam old) {
    super.didUpdateWidget(old);
    if (old.on != widget.on) _settle();
  }

  void _settle() {
    if (widget.on && !AppMotion.reduced(context)) {
      if (!_pass.isAnimating) _pass.repeat();
    } else if (_pass.isAnimating) {
      _pass.forward();
    }
  }

  @override
  void dispose() {
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _GleamPainter(_pass, widget.shape),
        child: widget.child,
      );
}

class _GleamPainter extends CustomPainter {
  _GleamPainter(this.pass, this.shape) : super(repaint: pass);

  final Animation<double> pass;
  final ShapeBorder shape;

  @override
  void paint(Canvas canvas, Size size) {
    final t = pass.value;
    if (t == 0 || t == 1) return;
    final area = Offset.zero & size;
    final wide = size.width * 0.45;
    final band = Rect.fromLTWH(
      -wide + (size.width + wide) * Curves.easeInOut.transform(t),
      0,
      wide,
      size.height,
    );
    canvas
      ..save()
      ..clipPath(shape.getOuterPath(area))
      ..drawRect(
        band,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment(-1, -0.3),
            end: Alignment(1, 0.3),
            colors: [Color(0x00FFFFFF), Color(0x8CFFFFFF), Color(0x00FFFFFF)],
          ).createShader(band),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_GleamPainter old) =>
      old.pass != pass || old.shape != shape;
}

/// The words, and in their place the logo's sun while the work goes on. The
/// words keep their room, so the button stays the same size.
///
/// An answer that comes at once never shows the sun. One that comes half way
/// turns it round where it is, so nothing flashes.
class _ButtonLabel extends StatefulWidget {
  const _ButtonLabel({
    required this.label,
    required this.icon,
    required this.isLoading,
  });

  final String label;
  final IconData? icon;
  final bool isLoading;

  @override
  State<_ButtonLabel> createState() => _ButtonLabelState();
}

class _ButtonLabelState extends State<_ButtonLabel>
    with SingleTickerProviderStateMixin {
  static const _small = 0.6;

  late final _swap =
      AnimationController(vsync: this, duration: AppMotion.quick);
  Timer? _patience;

  @override
  void initState() {
    super.initState();
    if (widget.isLoading) _wait();
  }

  @override
  void didUpdateWidget(_ButtonLabel old) {
    super.didUpdateWidget(old);
    if (old.isLoading == widget.isLoading) return;
    _patience?.cancel();
    widget.isLoading ? _wait() : _swap.reverse();
  }

  void _wait() => _patience = Timer(AppMotion.patience, _swap.forward);

  @override
  void dispose() {
    _patience?.cancel();
    _swap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    Widget part(double shown, Widget child) => ImageFiltered(
          enabled: !still && shown > 0 && shown < 1,
          imageFilter: ui.ImageFilter.blur(
            sigmaX: 0.01 + 2 * (1 - shown),
            sigmaY: 0.01 + 2 * (1 - shown),
            tileMode: TileMode.decal,
          ),
          child: Opacity(
            opacity: shown,
            // Still read out while the sun is in its place.
            alwaysIncludeSemantics: true,
            child: Transform.scale(
              scale: still ? 1 : _small + (1 - _small) * shown,
              child: child,
            ),
          ),
        );
    return AnimatedBuilder(
      animation: _swap,
      builder: (_, words) {
        final t = Curves.easeInOut.transform(_swap.value);
        return Stack(
          alignment: Alignment.center,
          children: [
            part(1 - t, words!),
            if (t > 0) part(t, const SunLoader(size: 28)),
          ],
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          if (widget.icon != null)
            IconSwap(
              child: Icon(widget.icon, key: ValueKey(widget.icon), size: 20),
            ),
          // Two lines, because Telugu and Kannada labels run long and a clipped
          // action is worse than a taller button.
          Flexible(
            child: Text(
              widget.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

/// Words that turn into what is going on, with the sun coming up beside them.
/// Always one line, so the button keeps its height.
class _TurningLabel extends StatefulWidget {
  const _TurningLabel({
    required this.label,
    required this.busyLabel,
    required this.isLoading,
  });

  final String label;
  final String busyLabel;
  final bool isLoading;

  @override
  State<_TurningLabel> createState() => _TurningLabelState();
}

class _TurningLabelState extends State<_TurningLabel> {
  Timer? _patience;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    if (widget.isLoading) _wait();
  }

  @override
  void didUpdateWidget(_TurningLabel old) {
    super.didUpdateWidget(old);
    if (old.isLoading == widget.isLoading) return;
    _patience?.cancel();
    widget.isLoading ? _wait() : _working = false;
  }

  void _wait() => _patience = Timer(
        AppMotion.patience,
        () => setState(() => _working = true),
      );

  @override
  void dispose() {
    _patience?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _working ? 1 : 0),
              duration: AppMotion.reduced(context)
                  ? Duration.zero
                  : AppMotion.dissolve,
              curve: AppMotion.easeOut,
              // The width only, so the words glide over to make room.
              builder: (_, up, sun) => SizedBox(
                width: (24 + AppSpacing.sm) * up,
                height: 24,
                child: up == 0
                    ? null
                    : OverflowBox(
                        alignment: AlignmentDirectional.centerStart,
                        minWidth: 24,
                        maxWidth: 24,
                        child: Opacity(
                          opacity: up,
                          child: Transform.scale(scale: up, child: sun),
                        ),
                      ),
              ),
              child: const SunLoader(size: 24),
            ),
            // Grows with the words, so they and the sun glide as one.
            AnimatedSize(
              duration: AppMotion.reduced(context)
                  ? Duration.zero
                  : AppMotion.dissolve,
              curve: AppMotion.easeOut,
              alignment: AlignmentDirectional.centerStart,
              clipBehavior: Clip.none,
              child: MorphText(
                _working ? widget.busyLabel : widget.label,
                maxLines: 1,
              ),
            ),
          ],
        ),
      );
}
