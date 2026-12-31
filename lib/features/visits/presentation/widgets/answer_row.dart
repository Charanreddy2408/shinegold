import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../data/models/visit_form.dart';
import '../../../../shared/utils/aside.dart';
import '../../../../shared/utils/l10n_ext.dart';
import '../../../../shared/widgets/plant_mark.dart';

/// One question and its answer. Tapping goes back to the question, when there
/// is a way back.
class AnswerRow extends StatelessWidget {
  const AnswerRow({
    super.key,
    required this.question,
    required this.answer,
    this.health,
    this.parts = const [],
    this.onTap,
  });

  /// An answer from the visit form. Null in [given] means it was left out.
  factory AnswerRow.given({
    Key? key,
    required String question,
    required FormAnswerDisplay? given,
    VisitFormTemplate? template,
    VoidCallback? onTap,
  }) =>
      AnswerRow(
        key: key,
        question: question,
        answer: switch (given?.displayValue(template: template)) {
          null || '' || '—' => null,
          final value => value,
        },
        health: PlantMark.healthOf(given?.answer ?? ''),
        parts: [
          if (given?.answerJson case final Map<dynamic, dynamic> codes)
            for (final (i, words)
                in given!.matrixEntries(template: template).entries.indexed)
              (
                words.key,
                words.value,
                PlantMark.healthOf('${codes.values.elementAt(i)}'),
              ),
        ],
        onTap: onTap,
      );

  final String question;
  final String? answer;

  /// How well it is doing, for answers that say so.
  final double? health;

  /// A question asked about several things: each with its own answer.
  final List<(String name, String answer, double? health)> parts;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (word, aside) = splitAside(answer ?? context.l10n.notAnswered);
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(splitAside(question).$1, style: text.bodyMedium),
                if (parts.isEmpty) ...[
                  Text(
                    word,
                    style: text.titleMedium?.copyWith(
                      color: answer == null ? AppColors.textMuted : null,
                    ),
                  ),
                  if (aside != null) Text(aside, style: text.bodyMedium),
                ] else
                  for (final (name, answer, health) in parts)
                    _Part(name: name, answer: answer, health: health),
              ],
            ),
          ),
          if (health case final health?) PlantMark(health, size: 44),
        ],
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return Semantics(button: true, child: InkWell(onTap: onTap, child: row));
  }
}

class _Part extends StatelessWidget {
  const _Part({
    required this.name,
    required this.answer,
    required this.health,
  });

  final String name;
  final String answer;
  final double? health;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          if (health case final health?) PlantMark(health, size: 28),
          Expanded(
            child: Text(
              name,
              style: text.bodyLarge?.copyWith(color: AppColors.ink),
            ),
          ),
          Text(answer, style: text.titleSmall),
        ],
      ),
    );
  }
}
