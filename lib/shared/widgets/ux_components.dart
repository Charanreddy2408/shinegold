
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../utils/cramped.dart';
import '../utils/enum_l10n.dart';
import '../utils/l10n_ext.dart';
import 'shine_card.dart';
import 'status_chip.dart';


/// A problem or a hint above the content, with one thing to do about it.
class FriendlyErrorBanner extends StatelessWidget {
  const FriendlyErrorBanner({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.wifi_off_rounded,
    this.actionLabel,
    this.isError = true,
  });

  final String message;
  final VoidCallback? onRetry;
  final IconData icon;

  /// What the button says when it is not "Retry".
  final String? actionLabel;

  /// Off for a hint: nothing is broken, so nothing is red.
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final button = onRetry == null
        ? null
        : TextButton(
            onPressed: onRetry,
            child: Text(actionLabel ?? context.l10n.retry),
          );
    final below = button != null && isCramped(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: isError ? AppColors.errorSoft : AppColors.infoSoft,
          shape: AppTheme.shape(AppSpacing.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    color: isError ? AppColors.error : AppColors.info,
                    size: 24,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      message,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.ink),
                    ),
                  ),
                  if (!below && button != null) button,
                ],
              ),
              if (below) button,
            ],
          ),
        ),
      ),
    );
  }
}

class CollapsibleSection extends StatelessWidget {
  const CollapsibleSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.initiallyExpanded = true,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        collapsedBackgroundColor: AppColors.surfaceCard,
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        leading: Icon(icon, color: AppColors.primary, size: 22),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// How the farm looks today. Four large targets with an icon and a word.
class ConditionSelector extends StatelessWidget {
  const ConditionSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final FarmHealthStatus? selected;
  final ValueChanged<FarmHealthStatus> onSelected;

  static const _options = [
    (FarmHealthStatus.healthy, Icons.eco_rounded, ShineTone.done),
    (FarmHealthStatus.needsWater, Icons.water_drop_rounded, ShineTone.info),
    (FarmHealthStatus.needsAttention, Icons.info_rounded, ShineTone.attention),
    (FarmHealthStatus.critical, Icons.warning_rounded, ShineTone.problem),
  ];

  @override
  Widget build(BuildContext context) {
    // Wrap, not a fixed-ratio grid, so a label that takes two lines makes its
    // tile taller instead of overflowing it.
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - AppSpacing.md) / 2;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final (option, icon, tone) in _options)
              SizedBox(
                width: tileWidth,
                child: Semantics(
                  selected: selected == option,
                  inMutuallyExclusiveGroup: true,
                  child: ShineCard(
                    onTap: () => onSelected(option),
                    color: selected == option
                        ? tone.background
                        : AppColors.surfaceCard,
                    accentColor: selected == option ? tone.foreground : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          selected == option
                              ? Icons.check_circle_rounded
                              : icon,
                          size: 32,
                          color: tone.foreground,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          width: double.infinity,
                          child: Text(
                            option.localized(context.l10n),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
