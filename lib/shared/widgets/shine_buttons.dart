import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import 'icon_swap.dart';
import 'press_scale.dart';
import 'sun_loader.dart';

/// The main action, in gold. One per screen.
///
/// While [isLoading] the label stays put, so the button never changes size or
/// leaves people guessing what is happening.
class ShinePrimaryButton extends StatelessWidget {
  const ShinePrimaryButton({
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

  /// Gold with its own light under it. A button that cannot be pressed stays
  /// flat and grey.
  static Widget _gold(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) =>
      states.contains(WidgetState.disabled)
          ? child!
          : DecoratedBox(
              decoration: ShapeDecoration(
                gradient: AppColors.sunGradient,
                shape: AppTheme.shape(AppSpacing.radiusMd),
              ),
              child: child,
            );

  @override
  Widget build(BuildContext context) {
    final off = isLoading || onPressed == null;
    return Container(
      width: double.infinity,
      decoration: ShapeDecoration(
        shape: AppTheme.shape(AppSpacing.radiusMd),
        shadows: off ? null : AppColors.sunShadow,
      ),
      child: Semantics(
        liveRegion: isLoading,
        child: PressScale(
          builder: (_, states) => FilledButton(
            statesController: states,
            onPressed: isLoading ? null : onPressed,
            style: ButtonStyle(backgroundBuilder: _gold),
            child: _ButtonLabel(label: label, icon: icon, isLoading: isLoading),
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
          child: _ButtonLabel(label: label, icon: icon, isLoading: isLoading),
        ),
      ),
    );
  }
}

class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({
    required this.label,
    required this.icon,
    required this.isLoading,
  });

  final String label;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The label moves over for the sun instead of jumping.
        AnimatedSize(
          duration:
              AppMotion.reduced(context) ? Duration.zero : AppMotion.quick,
          curve: AppMotion.easeOut,
          child: IconSwap(
            child: isLoading
                ? const Padding(
                    padding: EdgeInsets.only(top: 3, right: AppSpacing.sm),
                    child: SunLoader(size: 20),
                  )
                : icon == null
                    ? const SizedBox.shrink()
                    : Padding(
                        key: ValueKey(icon),
                        // Letters sit a little low in their line.
                        padding: const EdgeInsets.only(
                          top: 3,
                          right: AppSpacing.sm,
                        ),
                        child: Icon(icon, size: 20),
                      ),
          ),
        ),
        // Two lines, because Telugu and Kannada labels run long and a clipped
        // action is worse than a taller button.
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
