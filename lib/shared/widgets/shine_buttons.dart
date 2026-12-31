import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'press_scale.dart';

/// The main action. One per screen.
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
    this.onLeaf = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  /// Sun with dark text, for use on the leaf-coloured day card.
  final bool onLeaf;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Semantics(
        liveRegion: isLoading,
        child: PressScale(
          builder: (_, states) => FilledButton(
            statesController: states,
            onPressed: isLoading ? null : onPressed,
            style: onLeaf
                ? FilledButton.styleFrom(
                    backgroundColor: AppColors.sun,
                    foregroundColor: AppColors.ink,
                    iconColor: AppColors.ink,
                  )
                : null,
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
        if (isLoading) ...[
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          const SizedBox(width: AppSpacing.sm),
        ] else if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: AppSpacing.sm),
        ],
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
