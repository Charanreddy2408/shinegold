import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/choice_grid.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/glide.dart';
import '../../../shared/widgets/press_scale.dart';
import '../../../shared/widgets/shine_card.dart';
import '../widgets/pickup_slip.dart';
import 'weigh_answers.dart';

/// How good the crop is, what is taken off and why, and what that comes to.
/// The sum answers every tap.
class GradeStep extends StatelessWidget {
  const GradeStep({
    super.key,
    required this.answers,
    required this.rate,
    required this.checked,
    required this.onChanged,
  });

  final WeighAnswers answers;

  /// Null while there is no price for this crop.
  final CropRate? rate;
  final bool checked;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final grade = answers.grade;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.whichGrade),
        _sides(
          Glide(
            count: CropGrade.values.length,
            index: grade?.index ?? -1,
            radius: AppSpacing.radiusLg,
            builder: (context, keys) => IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  for (final (i, value) in CropGrade.values.indexed)
                    Expanded(
                      child: KeyedSubtree(
                        key: keys[i],
                        child: _GradeCard(
                          grade: value,
                          word: _word(l10n, value),
                          price: rate == null || rate!.of(value) == 0
                              ? null
                              : rupees(rate!.of(value)),
                          selected: value == grade,
                          onTap: () {
                            answers.choose(value);
                            onChanged();
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (checked && grade == null) _error(context, l10n.chooseGrade),
        SectionHeader(title: l10n.cutQuestion, subtitle: l10n.cutHelp),
        _sides(
          _CutStepper(
            cut: answers.cut,
            onChanged: (cut) {
              answers.setCut(cut);
              onChanged();
            },
          ),
        ),
        if (answers.cut > 0) ...[
          SectionHeader(title: l10n.whyCut),
          _sides(
            ChoiceGrid<CutReason>(
              values: CutReason.values,
              selected: answers.reason,
              nameOf: (reason) => PickupSlip.reasonOf(l10n, reason),
              onSelected: (reason) {
                answers.because(reason);
                onChanged();
              },
            ),
          ),
          if (checked && answers.reason == null)
            _error(context, l10n.chooseReason),
        ],
        const SizedBox(height: AppSpacing.xxl),
        _sides(_Sum(answers: answers, rate: rate)),
      ],
    );
  }

  static String _word(AppLocalizations l10n, CropGrade grade) =>
      switch (grade) {
        CropGrade.a => l10n.gradeBest,
        CropGrade.b => l10n.gradeGood,
        CropGrade.c => l10n.gradeFair,
      };

  static Widget _sides(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: child,
      );

  static Widget _error(BuildContext context, String message) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          0,
        ),
        child: Semantics(
          liveRegion: true,
          child: Text(
            message,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: AppColors.error),
          ),
        ),
      );
}

/// A big letter like the stamp on a crate, the word for it, and its price.
class _GradeCard extends StatelessWidget {
  const _GradeCard({
    required this.grade,
    required this.word,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final CropGrade grade;
  final String word;
  final String? price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: context.l10n.gradeName(grade.letter),
      child: PressScale(
        builder: (_, states) => Material(
          type: MaterialType.transparency,
          child: InkWell(
            statesController: states,
            onTap: onTap,
            customBorder: AppTheme.shape(AppSpacing.radiusLg),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: AppTheme.shape(
                  AppSpacing.radiusLg,
                  side: BorderSide(
                    color: selected ? const Color(0x00FFFFFF) : AppColors.field,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Text(grade.letter, style: text.displaySmall),
                    ),
                    Text(
                      word,
                      textAlign: TextAlign.center,
                      style: text.labelLarge,
                    ),
                    if (price != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          price!,
                          style: text.titleMedium,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CutStepper extends StatelessWidget {
  const _CutStepper({required this.cut, required this.onChanged});

  final double cut;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ShineCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          IconButton.filledTonal(
            onPressed: cut > 0 ? () => onChanged(cut - 1) : null,
            tooltip: l10n.takeLessOff,
            iconSize: 28,
            constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
            icon: const Icon(Icons.remove_rounded),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                '${kilos(cut)}%',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ),
          IconButton.filledTonal(
            onPressed:
                cut < WeighAnswers.mostCut ? () => onChanged(cut + 1) : null,
            tooltip: l10n.takeMoreOff,
            iconSize: 28,
            constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}

/// What the farmer gets. The number runs from the old sum to the new one.
class _Sum extends StatelessWidget {
  const _Sum({required this.answers, required this.rate});

  final WeighAnswers answers;
  final CropRate? rate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final paise = answers.grade == null ? 0 : rate?.of(answers.grade!) ?? 0;
    final now = Weighing(
      crates: answers.crates,
      grade: answers.grade ?? CropGrade.a,
      rate: paise,
      cut: answers.cut,
      at: DateTime(2000),
    );
    final paid = l10n.kgAmount(kilos((now.paidKg * 10).round() / 10));
    return ShineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.toPayFarmer, style: text.titleMedium),
          if (paise == 0)
            Text(
              answers.grade == null ? l10n.chooseGrade : l10n.priceToCome,
              style: text.headlineMedium,
            )
          else
            TweenAnimationBuilder<double>(
              tween: Tween(end: now.amount.toDouble()),
              duration:
                  AppMotion.reduced(context) ? Duration.zero : AppMotion.sheet,
              curve: AppMotion.easeOut,
              builder: (_, shown, __) => FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  rupees((shown / 100).round() * 100),
                  style: text.displaySmall,
                ),
              ),
            ),
          Text(
            paise == 0
                ? paid
                : l10n.kgAt(
                    kilos((now.paidKg * 10).round() / 10),
                    rupees(paise),
                  ),
            style: text.bodyMedium,
          ),
        ],
      ),
    );
  }
}
