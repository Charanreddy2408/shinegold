import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/utils/l10n_ext.dart';

/// One question with what was answered. Tapping goes back to it when [onTap] is
/// given.
class AnswerRow extends StatelessWidget {
  const AnswerRow({
    super.key,
    required this.question,
    required this.answer,
    this.onTap,
  });

  final String question;
  final String? answer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question, style: text.bodyMedium),
          Text(
            answer ?? context.l10n.notAnswered,
            style: text.titleMedium?.copyWith(
              color: answer == null ? AppColors.textMuted : null,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return Semantics(button: true, child: InkWell(onTap: onTap, child: row));
  }
}
