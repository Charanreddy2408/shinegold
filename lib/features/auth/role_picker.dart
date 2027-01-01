import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/motion/springy.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/glide.dart';
import '../../shared/widgets/press_scale.dart';

/// Who signs in, a farmer or somebody from Shine Gold: two people to point at,
/// so nobody has to read to get it right.
///
/// The gold pill slides behind the chosen one, who steps forward while the
/// other steps back. With [tall] they look over the edge of their cards, with
/// [low] each stands beside the word, and in between one turns into the other.
class RolePicker extends StatelessWidget {
  const RolePicker({
    super.key,
    required this.isFarmer,
    required this.onChanged,
    required this.height,
  });

  /// Null while it is not known yet who was here last.
  final bool? isFarmer;
  final ValueChanged<bool> onChanged;

  /// Of the cards. Below [low] they fade away.
  final double height;

  static const double low = 56;

  /// Larger letters need a taller card, the faces stay as they are.
  static double tall(BuildContext context) => 120 + _line(context) - _labelLine;

  static const double _labelLine = 24;
  static double _line(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(_labelLine);

  /// The pictures, decoded before the page that shows them opens.
  static Future<void> warmUp(BuildContext context) => Future.wait([
        for (final who in _Who.values)
          precacheImage(AssetImage(who.picture), context, onError: (_, __) {}),
      ]);

  /// They stand in the corner of the sheet.
  static final _radius = AppSpacing.inner(AppSpacing.radiusXl, AppSpacing.lg);

  @override
  Widget build(BuildContext context) {
    final high = math.max(height, low);
    final t = ((high - low) / (tall(context) - low)).clamp(0.0, 1.0);
    return SizedBox(
      height: math.max(0, height),
      // Put away, not thrown away, or they would come in again each time the
      // keyboard closes.
      child: Offstage(
        offstage: height <= 0,
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minHeight: high,
          maxHeight: high,
          child: Opacity(
            opacity: (height / low).clamp(0.0, 1.0),
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                // Where somebody can stand. The pill slides over these.
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    for (final _ in _Who.values)
                      Expanded(
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: const Color(0x99FFFFFF),
                            shape: AppTheme.shape(
                              _radius,
                              side: const BorderSide(color: Color(0xCCFFFFFF)),
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                  ],
                ),
                Glide(
                  count: _Who.values.length,
                  radius: _radius,
                  index: switch (isFarmer) {
                    null => -1,
                    true => 0,
                    false => 1
                  },
                  builder: (context, keys) => Row(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final (i, who) in _Who.values.indexed)
                        Expanded(
                          key: keys[i],
                          child: _Person(
                            who: who,
                            chosen: isFarmer == (who == _Who.farmer),
                            portrait: t,
                            onTap: () => onChanged(who == _Who.farmer),
                          ),
                        ),
                    ],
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

enum _Who {
  farmer('assets/people/farmer.webp', Icons.agriculture_rounded),
  staff('assets/people/executive.webp', Icons.badge_rounded);

  const _Who(this.picture, this.icon);

  final String picture;

  /// Should the picture ever be missing.
  final IconData icon;

  /// How wide the pictures are for their height.
  static const shape = 528 / 480;
}

class _Person extends StatelessWidget {
  const _Person({
    required this.who,
    required this.chosen,
    required this.portrait,
    required this.onTap,
  });

  final _Who who;
  final bool chosen;

  /// 0 beside the word, 1 above it.
  final double portrait;
  final VoidCallback onTap;

  /// How far the face looks over the edge of the card.
  static const _over = 32.0;
  static const _tick = 24.0;

  void _choose() {
    if (!chosen) unawaited(HapticFeedback.selectionClick());
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final name = switch (who) {
      _Who.farmer => l10n.farmer,
      _Who.staff => l10n.shineGoldStaff,
    };
    final beside = portrait < 0.5;
    final line = RolePicker._line(context);
    final shape = AppTheme.shape(RolePicker._radius);
    return Semantics(
      button: true,
      selected: chosen,
      inMutuallyExclusiveGroup: true,
      child: PressScale(
        builder: (_, states) => Material(
          type: MaterialType.transparency,
          child: InkWell(
            statesController: states,
            customBorder: shape,
            // The card gives way and the gold slides over: a ripple would only
            // be a stain on it.
            splashFactory: NoSplash.splashFactory,
            overlayColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? AppColors.leaf.withValues(alpha: 0.12)
                  : Colors.transparent,
            ),
            onTap: _choose,
            child: LayoutBuilder(
              builder: (context, card) {
                double at(double beside, double above) =>
                    lerpDouble(beside, above, portrait)!;
                final Size(:width, :height) = card.biggest;
                final under = line + AppSpacing.xs;
                final high = at(height - AppSpacing.xs, height + _over - under);
                final wide = high * _Who.shape;
                final left = at(AppSpacing.xs, (width - wide) / 2);
                return Springy(
                  to: chosen ? 1 : 0,
                  builder: (_, near, __) => Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: left,
                        bottom: at(0, under),
                        width: wide,
                        height: high,
                        child: _Arrives(
                          index: who.index,
                          child: Transform.scale(
                            scale: lerpDouble(0.94, 1.06, near),
                            alignment: Alignment.bottomCenter,
                            child: ColorFiltered(
                              colorFilter: _light(near.clamp(0.0, 1.0)),
                              child: _picture,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        // The shoulders fade out before the picture ends.
                        left: at(left + wide * 0.86, AppSpacing.sm),
                        right: AppSpacing.sm,
                        bottom: at(0, AppSpacing.sm),
                        height: at(height, line),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            beside ? _inTwo(name) : name,
                            semanticsLabel: name,
                            textAlign: TextAlign.center,
                            style: (beside ? text.labelLarge : text.titleMedium)
                                ?.copyWith(
                              color: chosen
                                  ? AppColors.ink
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      if (near > 0 && portrait > 0)
                        Positioned(
                          top: AppSpacing.sm,
                          right: AppSpacing.sm,
                          child: Opacity(
                            opacity: (near * portrait).clamp(0.0, 1.0),
                            child: Transform.scale(
                              scale: lerpDouble(0.25, 1, near),
                              alignment: Alignment.topRight,
                              child: const _Tick(size: _tick),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Beside the picture there is room for a long name only in two lines.
  static String _inTwo(String name) {
    final gap = name.lastIndexOf(' ');
    return gap < 0 ? name : name.replaceRange(gap, gap + 1, '\n');
  }

  Widget get _picture => Image.asset(
        who.picture,
        fit: BoxFit.contain,
        alignment: Alignment.bottomCenter,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => FittedBox(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Icon(who.icon, color: AppColors.leaf),
          ),
        ),
      );

  /// The one who stands back has a little less colour.
  static ColorFilter _light(double near) {
    final s = 0.72 + 0.28 * near;
    final lift = 12 * (1 - near);
    final r = 0.213 * (1 - s), g = 0.715 * (1 - s), b = 0.072 * (1 - s);
    return ColorFilter.matrix([
      r + s, g, b, 0, lift, //
      r, g + s, b, 0, lift,
      r, g, b + s, 0, lift,
      0, 0, 0, 1, 0,
    ]);
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.leaf,
          shape: BoxShape.circle,
        ),
        child: SizedBox.square(
          dimension: size,
          child: Icon(
            Icons.check_rounded,
            size: size * 2 / 3,
            color: Colors.white,
          ),
        ),
      );
}

/// They come up from behind their cards once the sheet is there, one after the
/// other. With reduced motion they only fade in.
class _Arrives extends StatelessWidget {
  const _Arrives({required this.index, required this.child});

  final int index;
  final Widget child;

  static const _wait = Duration(milliseconds: 320);
  static const _apart = Duration(milliseconds: 100);

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    final before = _wait + _apart * index;
    final whole = before + AppMotion.land;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: whole,
      curve: Interval(
        before.inMilliseconds / whole.inMilliseconds,
        1,
        curve: AppMotion.easeOut,
      ),
      builder: (_, here, child) => Opacity(
        opacity: here,
        child: Transform.translate(
          offset: Offset(0, still ? 0 : 24 * (1 - here)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
