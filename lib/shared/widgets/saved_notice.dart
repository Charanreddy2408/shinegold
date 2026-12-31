import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../providers/saved_data.dart';
import '../utils/date_text.dart';
import '../utils/l10n_ext.dart';

/// One quiet line that says how old the data is, shown only when the last
/// refresh failed. Tapping it tries again.
class SavedNotice extends StatelessWidget {
  const SavedNotice({super.key, required this.saved, required this.onRetry});

  final Saved<Object?> saved;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final at = saved.at;
    if (at == null || saved.error == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Material(
        color: AppColors.surfaceSunken,
        child: InkWell(
          onTap: onRetry,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    size: 20,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(updatedAgo(context, at))),
                  Text(
                    context.l10n.retry,
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(color: AppColors.leaf),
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
