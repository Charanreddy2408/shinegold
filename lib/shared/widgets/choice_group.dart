import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'choice_row.dart';

/// A question answered by tapping one of a few choices, with its name above and
/// its problem below.
class ChoiceGroup<T> extends StatelessWidget {
  const ChoiceGroup({
    super.key,
    required this.label,
    required this.values,
    required this.selected,
    required this.nameOf,
    required this.onSelected,
    this.error,
  });

  final String label;
  final List<T> values;
  final T? selected;
  final String Function(T value) nameOf;
  final ValueChanged<T> onSelected;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          ExcludeSemantics(child: Text(label, style: text.titleSmall)),
          ChoiceWrap(
            values: values,
            selected: selected,
            nameOf: nameOf,
            onSelected: onSelected,
          ),
          if (error != null)
            Text(
              error!,
              style: text.bodyMedium?.copyWith(color: AppColors.error),
            ),
        ],
      ),
    );
  }
}

/// Choices that go on to the next line when they do not fit.
class ChoiceWrap<T> extends StatelessWidget {
  const ChoiceWrap({
    super.key,
    required this.values,
    required this.selected,
    required this.nameOf,
    required this.onSelected,
  });

  final List<T> values;
  final T? selected;
  final String Function(T value) nameOf;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final value in values)
            ShineChoice(
              label: nameOf(value),
              selected: value == selected,
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
                onSelected(value);
              },
            ),
        ],
      );
}
