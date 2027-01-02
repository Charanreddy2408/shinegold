import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../motion/skeleton_reveal.dart';
import '../utils/cramped.dart';
import '../utils/l10n_ext.dart';
import 'animated_loading.dart';
import 'balanced_text.dart';
import 'glass_panel.dart';
import 'press_scale.dart';
import 'stat_tile.dart';

/// One number on the [GlassBoard].
class Reading {
  const Reading({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.write,
    this.waiting = false,
    this.thisWeek = 0,
    this.onTap,
  });

  final IconData icon;
  final String label;

  /// Null while it is not known. Never shown as 0.
  final double? value;

  /// The number is on its way for the first time. A grey shape keeps its place,
  /// and a dash is only for what could not be loaded.
  final bool waiting;
  final Color color;
  final String Function(double value)? write;

  /// How many of them are new since Monday.
  final int thisWeek;
  final VoidCallback? onTap;
}

/// What a home page counts, on one pane of glass. For the admin: the two
/// biggest numbers, the three that make up the company, and what is coming up.
/// For an executive the day itself stands on top ([head]) instead of the big
/// numbers. Thin lines keep them apart, never a pane on the pane.
class GlassBoard extends StatelessWidget {
  const GlassBoard({
    super.key,
    required this.main,
    required this.company,
    required this.ahead,
  }) : head = null;

  const GlassBoard.day({
    super.key,
    required Widget this.head,
    required this.company,
    required this.ahead,
  }) : main = const [];

  /// Seen on the glass without standing in front of the numbers.
  static const _line = Color(0x33034A28);

  /// What the day is about, across the whole pane.
  final Widget? head;
  final List<Reading> main;
  final List<Reading> company;
  final List<Reading> ahead;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          0,
        ),
        child: GlassPanel(
          child: LayoutBuilder(
            builder: (context, box) {
              Widget big(Reading r) => _Cell(r, big: true);
              Widget small(Reading r) => _Cell(r);
              final rows = [
                if (head case final head?)
                  [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: head,
                    ),
                  ],
                if (box.maxWidth > 620) ...[
                  [...main.map(big), ...company.map(big)],
                  ahead.map(_Line.new).toList(),
                ] else ...[
                  if (main.isNotEmpty) main.map(big).toList(),
                  if (isCramped(context))
                    for (final r in company.followedBy(ahead)) [_Line(r)]
                  else ...[
                    company.map(small).toList(),
                    ahead.map(_Line.new).toList(),
                  ],
                ],
              ].where((row) => row.isNotEmpty).toList();
              return Column(
                children: [
                  for (final (i, row) in rows.indexed) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        color: _line,
                        indent: AppSpacing.sm,
                        endIndent: AppSpacing.sm,
                      ),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (j, cell) in row.indexed) ...[
                            if (j > 0)
                              const VerticalDivider(
                                width: 1,
                                color: _line,
                                indent: AppSpacing.sm,
                                endIndent: AppSpacing.sm,
                              ),
                            Expanded(child: cell),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      );
}

/// The place of one reading, which opens what is behind its number.
class _Pane extends StatelessWidget {
  const _Pane({required this.reading, required this.child});

  final Reading reading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: reading.onTap != null,
        child: PressScale(
          builder: (_, states) => Material(
            type: MaterialType.transparency,
            child: InkWell(
              statesController: states,
              customBorder: AppTheme.shape(
                AppSpacing.inner(GlassPanel.radius, AppSpacing.sm),
              ),
              onTap: reading.onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Number extends StatelessWidget {
  const _Number(this.reading, this.style);

  final Reading reading;
  final TextStyle? style;

  /// Each number melts out of its own shape. In one for the whole pane the
  /// glass itself would fade.
  @override
  Widget build(BuildContext context) => SkeletonReveal(
        child: switch (reading.value) {
          final value? =>
            CountUp(value: value, write: reading.write, style: style),
          null when reading.waiting =>
            ShineShimmer(child: SkeletonLine(style: style, width: 48)),
          null => Text('–', style: style),
        },
      );
}

class _ReadingIcon extends StatelessWidget {
  const _ReadingIcon(this.reading);

  final Reading reading;

  @override
  Widget build(BuildContext context) => Icon(
        reading.icon,
        size: 20,
        // Pale gold needs some ink in it to be seen on glass.
        color: Color.lerp(reading.color, AppColors.ink, 0.35),
      );
}

/// The number, and under it what it counts.
class _Cell extends StatelessWidget {
  const _Cell(this.reading, {this.big = false});

  final Reading reading;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final number = (big ? text.displaySmall : text.headlineSmall)!;
    return _Pane(
      reading: reading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // One height for the row, whatever a long number shrinks to.
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(number.fontSize!) *
                number.height!,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Row(
                  spacing: AppSpacing.sm,
                  children: [
                    _ReadingIcon(reading),
                    _Number(reading, number),
                    if (reading.thisWeek > 0)
                      ThisWeekPill(
                        reading.thisWeek,
                        color: const Color(0xB3FFFFFF),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // Shrinks a little before it would break a long Kannada word.
          BalancedText(
            reading.label,
            style: text.labelMedium,
          ),
        ],
      ),
    );
  }
}

/// How many are new since Monday, beside the number they belong to.
class ThisWeekPill extends StatelessWidget {
  const ThisWeekPill(this.count, {super.key, this.color = AppColors.leafSoft});

  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(shape: const StadiumBorder(), color: color),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Text(
            context.l10n.newThisWeek(count),
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: AppColors.leaf),
          ),
        ),
      );
}

/// The reading on one line, its number at the end.
class _Line extends StatelessWidget {
  const _Line(this.reading);

  final Reading reading;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _Pane(
      reading: reading,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 24),
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            _ReadingIcon(reading),
            Expanded(
              child: Text(
                reading.label,
                style: text.labelMedium,
              ),
            ),
            _Number(reading, text.headlineSmall),
          ],
        ),
      ),
    );
  }
}
