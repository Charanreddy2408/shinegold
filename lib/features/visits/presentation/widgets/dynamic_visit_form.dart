import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../data/models/visit_form.dart';
import '../../../../shared/utils/aside.dart';
import '../../../../shared/utils/l10n_ext.dart';
import '../../../../shared/widgets/shine_card.dart';
import '../../../../shared/widgets/choice_grid.dart';
import '../../../../shared/widgets/plant_mark.dart';
import '../../../../shared/widgets/plant_scale.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_theme.dart';

typedef FormAnswersMap = Map<String, dynamic>;

/// The visit questions the office set up, one card each.
class DynamicVisitForm extends StatelessWidget {
  const DynamicVisitForm({
    super.key,
    required this.template,
    required this.answers,
    required this.onChanged,
    this.fieldErrors = const {},
    this.questionKeys = const {},
  });

  final VisitFormTemplate template;
  final FormAnswersMap answers;
  final ValueChanged<FormAnswersMap> onChanged;
  final Map<String, String> fieldErrors;

  /// Lets the page scroll to a question.
  final Map<String, GlobalKey> questionKeys;

  void _setAnswer(String key, dynamic value) {
    final next = Map<String, dynamic>.from(answers);
    final empty = value == null ||
        (value is String && value.isEmpty) ||
        (value is Iterable && value.isEmpty) ||
        (value is Map && value.isEmpty);
    if (empty) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final questions = [...template.questions]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final q in questions)
          if (q.questionType != FormQuestionType.sectionHeader)
            Padding(
              key: questionKeys[q.questionKey],
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: _QuestionCard(
                question: q,
                error: fieldErrors[q.questionKey],
                child: _input(q),
              ),
            )
          // Who, where and when are already at the top of the page.
          else if (q.questionKey != 'visit_metadata')
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Semantics(
                header: true,
                child: Text(
                  q.label,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
      ],
    );
  }

  Widget _input(FormQuestion q) {
    final answer = answers[q.questionKey];
    void set(dynamic value) => _setAnswer(q.questionKey, value);
    return switch (q.questionType) {
      FormQuestionType.singleChoice
          when PlantScale.fits(q.options.map((o) => o.value)) &&
              q.options.every((o) => splitAside(o.label).$2 == null) =>
        PlantScale<FormQuestionOption>(
          values: q.options,
          selected: q.options.where((o) => o.value == answer).firstOrNull,
          healthOf: (o) => PlantMark.healthOf(o.value)!,
          nameOf: (o) => o.label,
          onSelected: (o) => set(o.value),
        ),
      FormQuestionType.singleChoice => Column(
          children: [
            for (final o in q.options)
              _OptionRow(
                label: o.label,
                health: PlantMark.healthOf(o.value),
                selected: answer == o.value,
                single: true,
                onTap: () => set(o.value),
              ),
          ],
        ),
      FormQuestionType.multiChoice => _MultiChoice(
          question: q,
          values: [for (final v in answer as List? ?? const []) '$v'],
          onChanged: set,
        ),
      FormQuestionType.ratingScale =>
        _RatingScale(question: q, value: answer?.toString(), onChanged: set),
      FormQuestionType.matrix => _Matrix(
          question: q,
          values: {
            for (final e in (answer as Map? ?? const {}).entries)
              '${e.key}': '${e.value}',
          },
          onChanged: set,
        ),
      FormQuestionType.text || FormQuestionType.textarea => _TextInput(
          question: q,
          value: answer as String? ?? '',
          onChanged: set,
        ),
      FormQuestionType.sectionHeader => const SizedBox.shrink(),
    };
  }

  static List<FormAnswerEntry> toFormAnswers(
    VisitFormTemplate template,
    FormAnswersMap answers,
  ) {
    final entries = <FormAnswerEntry>[];
    for (final question in template.inputQuestions) {
      final raw = answers[question.questionKey];
      if (raw == null) continue;
      switch (question.questionType) {
        case FormQuestionType.multiChoice:
          entries.add(FormAnswerEntry(
            questionKey: question.questionKey,
            answerJson: (raw as List).map((e) => e.toString()).toList(),
          ));
        case FormQuestionType.matrix:
          entries.add(FormAnswerEntry(
            questionKey: question.questionKey,
            answerJson: Map<String, dynamic>.from(raw as Map),
          ));
        case FormQuestionType.ratingScale:
        case FormQuestionType.singleChoice:
        case FormQuestionType.text:
        case FormQuestionType.textarea:
          entries.add(FormAnswerEntry(
            questionKey: question.questionKey,
            answer: raw.toString(),
          ));
        case FormQuestionType.sectionHeader:
          break;
      }
    }
    return entries;
  }

  static Map<String, String> validateRequired(
    BuildContext context,
    VisitFormTemplate template,
    FormAnswersMap answers,
  ) {
    final errors = <String, String>{};
    for (final question in template.inputQuestions.where((q) => q.isRequired)) {
      final raw = answers[question.questionKey];
      if (raw == null) {
        errors[question.questionKey] = context.l10n.answerThisQuestion;
        continue;
      }
      if (raw is String && raw.trim().isEmpty) {
        errors[question.questionKey] = context.l10n.answerThisQuestion;
      } else if (raw is List && raw.isEmpty) {
        errors[question.questionKey] = context.l10n.selectAtLeastOneOption;
      } else if (raw is Map) {
        final rows = question.config?['rows'] as List<dynamic>? ?? [];
        if (raw.length < rows.length) {
          errors[question.questionKey] = context.l10n.pleaseCompleteAllRows;
        }
      }
    }
    return errors;
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.child,
    this.error,
  });

  final FormQuestion question;
  final Widget child;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (label, aside) = splitAside(question.label);
    final help = question.helpText?.trim() ?? '';
    return ShineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: text.titleMedium),
          if (aside != null) Text(aside, style: text.bodyMedium),
          // Nearly every question needs an answer, so only the few that do
          // not are marked.
          if (!question.isRequired) Text(context.l10n.optionalQuestion),
          if (help.isNotEmpty) Text(help, style: text.bodyMedium),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 20,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        error!,
                        style:
                            text.bodyMedium?.copyWith(color: AppColors.error),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          child,
        ],
      ),
    );
  }
}

/// A whole row to tap, for gloves and moving vehicles.
class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.selected,
    required this.single,
    required this.onTap,
    this.health,
  });

  final String label;

  /// Draws a plant next to an answer that says how something is doing.
  final double? health;
  final bool selected;

  /// One answer only, or as many as apply.
  final bool single;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch ((single, selected)) {
      (true, true) => Icons.radio_button_checked_rounded,
      (true, false) => Icons.radio_button_off_rounded,
      (false, true) => Icons.check_box_rounded,
      (false, false) => Icons.check_box_outline_blank_rounded,
    };
    final text = Theme.of(context).textTheme;
    final (word, aside) = splitAside(label);
    return Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: single,
      child: InkWell(
        onTap: onTap,
        customBorder: AppTheme.shape(AppSpacing.radiusMd),
        child: AnimatedContainer(
          duration: AppMotion.quick,
          constraints: const BoxConstraints(minHeight: AppSpacing.touchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: ShapeDecoration(
            color: AppColors.sunSoft.withValues(alpha: selected ? 1 : 0),
            shape: AppTheme.shape(
              AppSpacing.radiusMd,
              side: BorderSide(
                width: 1.5,
                color: AppColors.sunDeep.withValues(alpha: selected ? 1 : 0),
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(icon,
                  color: selected ? AppColors.leaf : AppColors.textMuted),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word,
                      style: text.bodyLarge?.copyWith(color: AppColors.ink),
                    ),
                    if (aside != null) Text(aside, style: text.bodyMedium),
                  ],
                ),
              ),
              if (health case final health?) PlantMark(health, size: 48),
            ],
          ),
        ),
      ),
    );
  }
}

class _MultiChoice extends StatelessWidget {
  const _MultiChoice({
    required this.question,
    required this.values,
    required this.onChanged,
  });

  final FormQuestion question;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;

  /// "No major issues" and a pest cannot both be true.
  static bool _isNothing(String value) =>
      value == 'none' || value.startsWith('no_');

  List<String> _toggled(String value) => values.contains(value)
      ? [...values.where((v) => v != value)]
      : [
          ...values.where((v) => _isNothing(v) == _isNothing(value)),
          value,
        ];

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final o in question.options)
            _OptionRow(
              label: o.label,
              selected: values.contains(o.value),
              single: false,
              onTap: () => onChanged(_toggled(o.value)),
            ),
        ],
      );
}

/// Every step of the scale is in view and none is chosen until it is tapped.
class _RatingScale extends StatelessWidget {
  const _RatingScale({
    required this.question,
    required this.value,
    required this.onChanged,
  });

  final FormQuestion question;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final min = (question.config?['min'] as num?)?.toInt() ?? 1;
    final max = (question.config?['max'] as num?)?.toInt() ?? 5;
    final low = question.config?['min_label'] as String?;
    final high = question.config?['max_label'] as String?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceGrid<int>(
          values: [for (var i = min; i <= max; i++) i],
          selected: int.tryParse(value ?? ''),
          nameOf: (i) => '$i',
          onSelected: (i) => onChanged('$i'),
        ),
        if (low != null || high != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.lg,
              children: [
                Expanded(child: Text(low == null ? '' : '$min = $low')),
                Expanded(
                  child: Text(
                    high == null ? '' : '$max = $high',
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Matrix extends StatelessWidget {
  const _Matrix({
    required this.question,
    required this.values,
    required this.onChanged,
  });

  final FormQuestion question;
  final Map<String, String> values;
  final ValueChanged<Map<String, String>> onChanged;

  List<(String, String)> _entries(String name) => [
        for (final e in question.config?[name] as List? ?? const [])
          if (e is Map) ('${e['key']}', '${e['label'] ?? e['key']}'),
      ];

  @override
  Widget build(BuildContext context) {
    final columns = _entries('columns');
    final plants = PlantScale.fits(columns.map((c) => c.$1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        for (final (row, label) in _entries('rows'))
          Semantics(
            container: true,
            explicitChildNodes: true,
            label: label,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(
                  child: Text(
                    label,
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: AppColors.ink),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (plants)
                  PlantScale<(String, String)>(
                    values: columns,
                    selected:
                        columns.where((c) => c.$1 == values[row]).firstOrNull,
                    healthOf: (c) => PlantMark.healthOf(c.$1)!,
                    nameOf: (c) => c.$2,
                    onSelected: (c) => onChanged({...values, row: c.$1}),
                  )
                else
                  ChoiceGrid<(String, String)>(
                    values: columns,
                    selected:
                        columns.where((c) => c.$1 == values[row]).firstOrNull,
                    nameOf: (c) => c.$2,
                    onSelected: (c) => onChanged({...values, row: c.$1}),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TextInput extends StatefulWidget {
  const _TextInput({
    required this.question,
    required this.value,
    required this.onChanged,
  });

  final FormQuestion question;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_TextInput> createState() => _TextInputState();
}

class _TextInputState extends State<_TextInput> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _TextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final long = widget.question.questionType == FormQuestionType.textarea;
    return Semantics(
      label: widget.question.label,
      child: TextField(
        controller: _controller,
        onChanged: widget.onChanged,
        minLines: long ? 3 : 1,
        maxLines: long ? 8 : 1,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: context.l10n.enterYourResponse),
      ),
    );
  }
}
