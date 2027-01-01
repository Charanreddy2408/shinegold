import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/utils/cramped.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/meadow.dart';
import '../../shared/widgets/shine_logo.dart';
import '../../shared/widgets/sky_field.dart';
import 'welcome_word.dart';

/// The pages before the app itself: the meadow with the logo in the sun, and
/// the form on a sheet in front of it. On a wide screen they stand side by
/// side.
///
/// With the keyboard open, or on a small phone, the scene gives its room to
/// the form.
class EntryScene extends StatelessWidget {
  const EntryScene({
    super.key,
    this.title,
    this.below,
    required this.child,
    this.bottom,
  });

  static const double _wide = 900;

  /// Without one the page greets.
  final String? title;

  /// Under the title, still on the sky. Put away while somebody types.
  final Widget? below;
  final Widget child;

  /// The one main button, always in reach.
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final typing = media.viewInsets.bottom > 0;
    final roomy = !typing && media.size.height >= 780 && !isCramped(context);
    if (media.size.width >= _wide && media.size.height >= 560) {
      return _sideBySide(context);
    }
    return Scaffold(
      bottomNavigationBar: bottom,
      body: Column(
        children: [
          Meadow(
            calm: typing,
            sun: roomy ? const Alignment(0, -0.36) : const Alignment(-0.72, 0),
            land: _corner + (roomy ? _field : _strip),
            child: OnSky(
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  width: double.infinity,
                  child: roomy ? _centred() : _inLine(typing),
                ),
              ),
            ),
          ),
          Expanded(child: _Sheet(child: child)),
        ],
      ),
    );
  }

  static const _corner = AppSpacing.radiusXl;

  /// The land in sight between the title and the sheet.
  static const double _field = 88;
  static const double _strip = 24;

  Widget _centred() => Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.xxl,
          bottom: _corner + _field,
        ),
        child: Column(
          children: [
            const FlyingLogo(size: 136),
            // The greeting has its own air above the letters.
            SizedBox(height: title == null ? 0 : AppSpacing.sm),
            _Title(title, big: true),
            if (below != null) ...[
              const SizedBox(height: AppSpacing.xs),
              below!,
            ],
          ],
        ),
      );

  Widget _inLine(bool typing) => Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: _corner + _strip,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                spacing: AppSpacing.lg,
                children: [
                  FlyingLogo(size: typing ? 44 : 64),
                  Expanded(child: _Title(title)),
                ],
              ),
            ),
            if (below != null && !typing) below!,
          ],
        ),
      );

  Widget _sideBySide(BuildContext context) => Scaffold(
        body: Row(
          children: [
            const Expanded(
              child: Meadow(
                sun: Alignment(0, -0.28),
                horizon: 0.72,
                child: Align(
                  alignment: Alignment(0, -0.4),
                  child: FlyingLogo(size: 300),
                ),
              ),
            ),
            SizedBox(
              width: 520,
              child: ColoredBox(
                color: AppColors.canvas,
                child: SafeArea(
                  left: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxWidth: 440, maxHeight: 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: AppSpacing.xxxl),
                          _Title(title, big: true),
                          if (below != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Center(child: below!),
                          ],
                          Expanded(child: child),
                          if (bottom != null) bottom!,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// The logo, flying from its place on one page to its place on the next.
class FlyingLogo extends StatelessWidget {
  const FlyingLogo({
    super.key,
    required this.size,
    this.grown = kAlwaysCompleteAnimation,
  });

  final double size;
  final Animation<double> grown;

  @override
  Widget build(BuildContext context) => Hero(
        tag: FlyingLogo,
        // When the page it flies to is replaced on the way, such as by a
        // sign-in that is already answered, nobody takes the copy away. So it
        // goes by itself.
        flightShuttleBuilder: (_, __, ___, ____, _____) =>
            TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: AppMotion.reveal + AppMotion.quick,
          builder: (_, done, child) =>
              done < 1 ? child! : const SizedBox.shrink(),
          child: FittedBox(child: ShineLogo(size: size)),
        ),
        child: ShineLogo(size: size, grown: grown),
      );
}

class _Title extends StatelessWidget {
  const _Title(this.title, {this.big = false});

  final String? title;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    if (title == null) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: big ? AppSpacing.lg : 0),
        child: WelcomeWord(big: big),
      );
    }
    final text = Theme.of(context).textTheme;
    final words = BalancedText(
      title,
      maxLines: 2,
      textAlign: big ? TextAlign.center : TextAlign.start,
      style: big ? text.displaySmall : text.headlineSmall,
    );
    return Semantics(
      header: true,
      child: big
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: SizedBox(width: double.infinity, child: words),
            )
          : words,
    );
  }
}

/// The sheet in front of the hills. It rises into place once, as the scene
/// comes to rest.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        // Reaches up under the foot of the meadow, so the round corners show
        // hills behind them.
        builder: (context, box) => OverflowBox(
          alignment: Alignment.bottomCenter,
          minHeight: box.maxHeight + AppSpacing.radiusXl,
          maxHeight: box.maxHeight + AppSpacing.radiusXl,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: AppMotion.reduced(context) ? 0 : 1, end: 0),
            duration: AppMotion.reveal,
            curve: AppMotion.easeOut,
            builder: (_, down, child) => Transform.translate(
              offset: Offset(0, 72 * down),
              child: child,
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppSpacing.radiusXl),
                ),
                boxShadow: AppColors.barShadow,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
}
