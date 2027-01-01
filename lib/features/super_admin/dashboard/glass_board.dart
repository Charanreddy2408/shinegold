import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/balanced_text.dart';
import '../../../shared/widgets/glass_panel.dart';
import '../../../shared/widgets/press_scale.dart';
import '../../../shared/widgets/stat_tile.dart';

/// One number on the [GlassBoard].
class Reading {
  const Reading({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.write,
    this.thisWeek = 0,
    this.onTap,
  });

  final IconData icon;
  final String label;

  /// Null while it is not known. Never shown as 0.
  final double? value;
  final Color color;
  final String Function(double value)? write;

  /// How many of them are new since Monday.
  final int thisWeek;
  final VoidCallback? onTap;
}

/// Everything the company counts, on one pane of glass: the two biggest
/// numbers, the three that make up the company, and what is coming up.
class GlassBoard extends StatelessWidget {
  const GlassBoard({
    super.key,
    required this.main,
    required this.company,
    required this.ahead,
  });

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
              final rows = box.maxWidth > 620
                  ? [
                      [...main.map(big), ...company.map(big)],
                      ahead.map(_Line.new).toList(),
                    ]
                  : isCramped(context)
                      ? [
                          main.map(big).toList(),
                          for (final r in company.followedBy(ahead)) [_Line(r)],
                        ]
                      : [
                          main.map(big).toList(),
                          company.map(small).toList(),
                          ahead.map(_Line.new).toList(),
                        ];
              return Column(
                spacing: AppSpacing.sm,
                children: [
                  for (final row in rows)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.sm,
                        children: [
                          for (final cell in row) Expanded(child: cell)
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
}

/// A thinner pane on the big one, for one reading.
class _Pane extends StatelessWidget {
  const _Pane({required this.reading, required this.child});

  final Reading reading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = AppSpacing.inner(GlassPanel.radius, AppSpacing.sm);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );
    return MergeSemantics(
      child: Semantics(
        button: reading.onTap != null,
        child: PressScale(
          builder: (_, states) => GlassRim(
            radius: radius,
            child: Material(
              color: const Color(0x52FFFFFF),
              shape: shape,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                statesController: states,
                onTap: reading.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 10,
                  ),
                  child: child,
                ),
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

  @override
  Widget build(BuildContext context) => reading.value == null
      ? Text('–', style: style)
      : CountUp(value: reading.value!, write: reading.write, style: style);
}

class _ReadingIcon extends StatelessWidget {
  const _ReadingIcon(this.reading);

  final Reading reading;

  @override
  Widget build(BuildContext context) => Icon(
        reading.icon,
        size: 20,
        // Pale gold needs some ink in it to be seen on glass.
        color: Color.lerp(reading.color, AppColors.ink, 0.18),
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
    final number =
        (big ? text.displaySmall : text.headlineSmall)!.copyWith(height: 1.2);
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
                      DecoratedBox(
                        decoration: const ShapeDecoration(
                          shape: StadiumBorder(),
                          color: Color(0xB3FFFFFF),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          child: Text(
                            context.l10n.newThisWeek(reading.thisWeek),
                            style: text.labelMedium?.copyWith(
                              color: AppColors.leaf,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // Shrinks a little before it would break a long Kannada word.
          BalancedText(
            reading.label,
            style: text.labelMedium?.copyWith(height: 1.35),
          ),
        ],
      ),
    );
  }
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
        constraints: const BoxConstraints(minHeight: 28),
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            _ReadingIcon(reading),
            Expanded(
              child: Text(
                reading.label,
                style: text.labelMedium?.copyWith(height: 1.25),
              ),
            ),
            _Number(reading, text.headlineSmall?.copyWith(height: 1.2)),
          ],
        ),
      ),
    );
  }
}
