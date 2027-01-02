import 'package:flutter/material.dart';

import '../../core/network/trouble.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../motion/dissolve.dart';
import '../utils/l10n_ext.dart';
import 'balanced_text.dart';
import 'shine_buttons.dart';
import 'weather_art.dart';

/// Nothing to show: says what this place is and what to do next.
class ShineEmptyState extends StatelessWidget {
  const ShineEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
    this.weather,
  });

  /// Loading failed. Names the problem and offers another try.
  factory ShineEmptyState.error({
    Key? key,
    required BuildContext context,
    required String message,
    required VoidCallback onRetry,
    Object? error,
  }) =>
      ShineEmptyState(
        key: key,
        // Only seen when there is no scene for it: the app is too old.
        icon: Icons.system_update_rounded,
        weather: weatherOf(Trouble.of(error)),
        title: message,
        action: ShineSecondaryButton(
          label: context.l10n.retry,
          icon: Icons.refresh_rounded,
          onPressed: onRetry,
        ),
      );

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  /// The scene of a problem. Without one the [icon] rises over the field.
  final Weather? weather;

  static Weather? weatherOf(Trouble trouble) => switch (trouble) {
        Trouble.offline => Weather.cloudy,
        Trouble.server || Trouble.other => Weather.storm,
        Trouble.maintenance || Trouble.notReady => Weather.digging,
        Trouble.outdated => null,
        Trouble.notAllowed => Weather.fenced,
        Trouble.gone => Weather.lost,
      };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Scrolls when the space is short, such as under a calendar.
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              WeatherArt(
                weather ?? Weather.clear,
                icon: weather == null ? icon : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: BalancedText(
                  title,
                  textAlign: TextAlign.center,
                  style: text.titleMedium,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  width: double.infinity,
                  child: BalancedText(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: text.bodyMedium,
                  ),
                ),
              ],
              if (action != null) ...[
                const SizedBox(height: AppSpacing.xxl),
                SizedBox(width: 240, child: action!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ShineSearchBar extends StatelessWidget {
  const ShineSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    this.onFilterTap,
    this.filterActive = false,
    this.filterCount = 0,
    this.filterTooltip,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback? onFilterTap;

  /// Shows on the filter button that the list below is narrowed.
  final bool filterActive;

  /// How many filters are on, written on the button.
  final int filterCount;

  /// Where the button offers something other than the usual filters.
  final String? filterTooltip;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final hintStyle = Theme.of(context).inputDecorationTheme.hintStyle;
    return Row(
      children: [
        Expanded(
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => Dissolve(
              controller: controller,
              hint: hint,
              hintStyle: hintStyle,
              builder: (context, dissolving) => TextField(
                controller: controller,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                autofocus: autofocus,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: hint,
                  hintMaxLines: 1,
                  hintStyle: dissolving
                      ? hintStyle?.copyWith(color: Colors.transparent)
                      : null,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: value.text.isEmpty && !dissolving
                      ? null
                      : _ClearCross(
                          shown: value.text.isNotEmpty,
                          onPressed: () {
                            controller.clear();
                            onChanged?.call('');
                          },
                        ),
                ),
              ),
            ),
          ),
        ),
        if (onFilterTap != null) ...[
          const SizedBox(width: AppSpacing.sm),
          IconButton.outlined(
            onPressed: onFilterTap,
            tooltip: filterTooltip ??
                (filterCount == 0
                    ? context.l10n.filters
                    : context.l10n.filtersOn(filterCount)),
            isSelected: filterActive,
            style: IconButton.styleFrom(
              fixedSize: const Size.square(56),
              backgroundColor:
                  filterActive ? AppColors.leafSoft : AppColors.surfaceCard,
              foregroundColor: AppColors.leaf,
              side: BorderSide(
                color: filterActive ? AppColors.leaf : AppColors.field,
                width: filterActive ? 2 : 1,
              ),
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
            ),
            icon: Badge.count(
              count: filterCount,
              isLabelVisible: filterCount > 0,
              backgroundColor: AppColors.leaf,
              textColor: Colors.white,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ],
    );
  }
}

/// Grows with the first letter and shrinks away with the last.
class _ClearCross extends StatelessWidget {
  const _ClearCross({required this.shown, required this.onPressed});

  final bool shown;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: shown ? 1 : 0),
        duration: AppMotion.quick,
        curve: AppMotion.easeOut,
        builder: (context, size, child) => Opacity(
          opacity: size,
          child: Transform.scale(
            scale: AppMotion.reduced(context) ? 1 : 0.25 + 0.75 * size,
            child: child,
          ),
        ),
        child: IgnorePointer(
          ignoring: !shown,
          child: IconButton(
            tooltip: context.l10n.clearLabel,
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: onPressed,
          ),
        ),
      );
}

/// Title of a group of content, with an optional action at the end.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.atTop = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  /// The first thing on its page: nothing above it to keep away from.
  final bool atTop;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        atTop ? AppSpacing.sm : AppSpacing.xxl,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
