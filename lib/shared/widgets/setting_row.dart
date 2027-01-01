import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'stat_tile.dart';
import 'status_chip.dart';
import 'sun_loader.dart';

/// One thing about you or the app, on one line inside a `RowGroup`. With
/// [onTap] it can be changed and says so with an arrow.
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.icon,
    required this.title,
    this.value,
    this.tone = ShineTone.done,
    this.onTap,
    this.busy = false,
    this.danger = false,
  });

  /// Where the hairline between two rows starts.
  static const double indent = 72;

  final IconData icon;
  final String title;
  final String? value;

  /// Only for a row that says something is wrong.
  final ShineTone tone;
  final VoidCallback? onTap;
  final bool busy;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                spacing: AppSpacing.lg,
                children: [
                  TintIcon(
                    icon: icon,
                    tone: danger ? ShineTone.problem : tone,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: text.titleMedium?.copyWith(
                              color: danger ? AppColors.error : null),
                        ),
                        if (value != null) Text(value!, style: text.bodyMedium),
                      ],
                    ),
                  ),
                  if (busy)
                    const SunLoader()
                  else if (onTap != null && !danger)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textMuted,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
