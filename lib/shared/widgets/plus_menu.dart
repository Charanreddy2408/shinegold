import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import 'press_scale.dart';
import 'stat_tile.dart';

/// Everything behind the plus: what can be added, and the pages that are not a
/// tab.
class PlusMenu {
  const PlusMenu({required this.add, required this.open});

  final List<PlusAction> add;
  final List<PlusPlace> open;
}

/// One thing the plus can start.
class PlusAction {
  const PlusAction({
    required this.icon,
    required this.word,
    required this.title,
    required this.run,
  });

  final IconData icon;

  /// One word, under the circle.
  final String word;

  /// What it does in full, for a screen reader and a long press.
  final String title;
  final VoidCallback run;
}

/// A page that is not a tab.
class PlusPlace {
  const PlusPlace({
    required this.icon,
    required this.title,
    required this.run,
  });

  final IconData icon;
  final String title;
  final VoidCallback run;
}

/// The gold plus of the navigation. [turn] goes from 0, a plus, to 1, a cross.
class PlusButton extends StatelessWidget {
  const PlusButton({
    super.key,
    required this.onPressed,
    this.turn = const AlwaysStoppedAnimation(0),
    this.open = false,
  });

  static const double size = 64;

  final VoidCallback onPressed;
  final Animation<double> turn;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final label = open ? context.l10n.close : context.l10n.menu;
    return Tooltip(
      message: label,
      preferBelow: false,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        expanded: open,
        label: label,
        child: PressScale(
          builder: (_, states) => DecoratedBox(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.sunGradient,
              boxShadow: AppColors.sunShadow,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: const CircleBorder(),
                statesController: states,
                onTap: onPressed,
                child: SizedBox.square(
                  dimension: size,
                  child: RotationTransition(
                    // An eighth of a turn makes a cross of a plus.
                    turns: turn.drive(Tween(begin: 0, end: 0.125)),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 32,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the card of the plus shows: a row of circles for what can be added, and
/// under it the pages to open.
///
/// The parts come into sight as the edge of the card passes them: [shown] goes
/// from 0 to 1 with the card. [fromBottom] says which end shows first.
class PlusMenuList extends StatelessWidget {
  const PlusMenuList({
    super.key,
    required this.menu,
    required this.shown,
    required this.onChosen,
    this.fromBottom = true,
  });

  final PlusMenu menu;
  final Animation<double> shown;
  final ValueChanged<VoidCallback> onChosen;
  final bool fromBottom;

  /// From the edge of the card to its words.
  static const double side = AppSpacing.lg + AppSpacing.xs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final parts = [
      _Title(l10n.addSomething),
      Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.sm,
          bottom: AppSpacing.lg,
        ),
        child: _AddRow(actions: menu.add, onChosen: onChosen),
      ),
      _Title(l10n.openSomething),
      const SizedBox(height: AppSpacing.xs),
      for (final place in menu.open)
        _PlaceRow(place: place, onTap: () => onChosen(place.run)),
    ];
    return SingleChildScrollView(
      // The last row stays in sight where not all of them fit.
      padding: const EdgeInsets.only(top: side, bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, part) in parts.indexed)
            _Passed(
              shown: shown,
              at: (fromBottom ? parts.length - 1 - i : i) / parts.length,
              rise: fromBottom ? AppSpacing.lg : -AppSpacing.sm,
              child: part,
            ),
        ],
      ),
    );
  }
}

/// Comes into sight when the edge of the card has reached [at] of its way.
class _Passed extends StatelessWidget {
  const _Passed({
    required this.shown,
    required this.at,
    required this.rise,
    required this.child,
  });

  final Animation<double> shown;
  final double at;
  final double rise;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) {
      return FadeTransition(opacity: shown, child: child);
    }
    // The last ones are there a little before the card has come to rest.
    final start = at * 0.64;
    final part = shown.drive(
      CurveTween(curve: Interval(start, start + 0.32, curve: Curves.easeOut)),
    );
    return FadeTransition(
      opacity: part,
      child: AnimatedBuilder(
        animation: part,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, rise * (1 - part.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.words);

  final String words;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: PlusMenuList.side),
        child: Semantics(
          header: true,
          child: Text(words, style: Theme.of(context).textTheme.headlineSmall),
        ),
      );
}

/// The circles, the first and the last in line with the words above them.
class _AddRow extends StatelessWidget {
  const _AddRow({required this.actions, required this.onChosen});

  final List<PlusAction> actions;
  final ValueChanged<VoidCallback> onChosen;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final circle =
              box.maxWidth < 340 ? AppSpacing.touchTarget : _AddCircle.full;
          final step = (box.maxWidth - 2 * PlusMenuList.side - circle) /
              (actions.length - 1);
          return Padding(
            // Each has the whole step for its word and for the finger.
            padding: EdgeInsets.symmetric(
              horizontal: PlusMenuList.side - (step - circle) / 2,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final action in actions)
                  Expanded(
                    child: _AddCircle(
                      action: action,
                      size: circle,
                      onTap: () => onChosen(action.run),
                    ),
                  ),
              ],
            ),
          );
        },
      );
}

class _AddCircle extends StatelessWidget {
  const _AddCircle({
    required this.action,
    required this.size,
    required this.onTap,
  });

  static const double full = 56;

  final PlusAction action;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: action.title,
        excludeFromSemantics: true,
        child: Semantics(
          button: true,
          label: action.title,
          excludeSemantics: true,
          onTap: onTap,
          child: PressScale(
            builder: (_, states) => GestureDetector(
              // The word starts it as well.
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Column(
                children: [
                  Material(
                    color: AppColors.leafSoft,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      statesController: states,
                      splashColor: AppColors.lime.withValues(alpha: 0.24),
                      highlightColor: AppColors.lime.withValues(alpha: 0.12),
                      onTap: onTap,
                      child: SizedBox.square(
                        dimension: size,
                        child: Icon(
                          action.icon,
                          size: 24,
                          color: AppColors.leaf,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        action.word,
                        maxLines: 1,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.place, required this.onTap});

  final PlusPlace place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            splashColor: AppColors.lime.withValues(alpha: 0.16),
            highlightColor: AppColors.lime.withValues(alpha: 0.08),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlusMenuList.side,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    TintIcon(icon: place.icon),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Text(
                        place.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 24,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
