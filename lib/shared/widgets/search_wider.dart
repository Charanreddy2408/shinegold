import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import 'shine_bottom_nav.dart';
import 'shine_buttons.dart';

/// What to do when the search of one list finds nothing: look for the same
/// words in the whole app, or clear them.
class SearchWider extends StatelessWidget {
  const SearchWider({super.key, required this.query, this.onClear});

  final String query;
  final VoidCallback? onClear;

  static const _longest = 24;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final search = ShineShell.searchFor(context);
    final words = query.trim();
    final shown = words.characters.length > _longest
        ? '${words.characters.take(_longest)}…'
        : words;
    final wider = search != null && words.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (wider)
          ShineSecondaryButton(
            label: l10n.searchWholeAppFor(shown),
            icon: Icons.search_rounded,
            onPressed: () => search(words),
          ),
        if (onClear != null)
          wider
              ? TextButton(onPressed: onClear, child: Text(l10n.clearFilters))
              : ShineSecondaryButton(
                  label: l10n.clearFilters,
                  onPressed: onClear,
                ),
      ],
    );
  }
}
