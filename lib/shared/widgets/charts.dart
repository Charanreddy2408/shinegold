import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import 'animated_loading.dart';
import 'shine_card.dart';

/// One counted thing in a graph.
class ChartPart {
  const ChartPart({
    required this.label,
    required this.value,
    required this.color,
    this.text,
    this.onTap,
  });

  final String label;
  final double value;
  final Color color;

  /// How the value is written. The whole number when left out.
  final String? text;
  final VoidCallback? onTap;

  String get shown => text ?? '${value.round()}';
}

/// A white card with the graph's name, for one graph.
class ChartCard extends StatelessWidget {
  const ChartCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.margin = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.lg,
      AppSpacing.lg,
      0,
    ),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: margin,
      child: ShineCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(title, style: text.titleMedium),
                      ),
                      if (subtitle != null)
                        Text(subtitle!, style: text.bodySmall),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            child,
          ],
        ),
      ),
    );
  }
}

/// Grows from nothing to its value once, and moves on from there.
class _Grow extends StatelessWidget {
  const _Grow({required this.to, required this.builder});

  final double to;
  final Widget Function(double value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: to),
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.reveal,
        curve: AppMotion.easeOut,
        builder: (_, value, __) => builder(value),
      );
}

/// A [ChartCard] while its numbers are on their way. Put it in a
/// [ShineShimmer].
class ChartSkeleton extends StatelessWidget {
  const ChartSkeleton.ring({super.key}) : _ring = true;
  const ChartSkeleton.columns({super.key}) : _ring = false;

  final bool _ring;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: ShineCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            SkeletonLine(style: text.titleMedium, width: 128),
            if (_ring)
              Row(
                spacing: AppSpacing.lg,
                children: [
                  const _RingBone(),
                  Expanded(
                    child: Column(
                      children: [
                        for (final width in const [96.0, 72.0, 88.0])
                          SizedBox(
                            height: 32,
                            child: Row(
                              children: [
                                const SkeletonBone(height: 12, width: 12),
                                const SizedBox(width: AppSpacing.sm),
                                Flexible(
                                  child: SkeletonBone(height: 12, width: width),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpacing.sm,
                children: [
                  for (final height in const [84.0, 56.0, 32.0, 64.0, 40.0, 24.0])
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: AppSpacing.sm,
                          children: [
                            SkeletonBone(height: height, width: 24),
                            const SkeletonBone(height: 12, width: 24),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RingBone extends StatelessWidget {
  const _RingBone();

  @override
  Widget build(BuildContext context) => const Stack(
        alignment: Alignment.center,
        children: [
          SkeletonBone(height: 112, width: 112, radius: 56),
          DecoratedBox(
            decoration: ShapeDecoration(
              color: AppColors.surfaceCard,
              shape: CircleBorder(),
            ),
            child: SizedBox.square(dimension: 86),
          ),
        ],
      );
}

/// What a whole is made of, with every part named and counted beside it.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.parts,
    required this.total,
    required this.totalLabel,
  });

  final List<ChartPart> parts;
  final String total;
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = [
      for (final part in parts)
        if (part.value > 0) part,
    ];
    final ring = SizedBox.square(
      dimension: 112,
      child: _Grow(
        to: 1,
        builder: (t) => CustomPaint(
          painter: _DonutPainter(shown, t),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  total,
                  textScaler: TextScaler.noScaling,
                  style: text.headlineMedium?.copyWith(height: 1),
                ),
                SizedBox(
                  width: 64,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      totalLabel,
                      textScaler: TextScaler.noScaling,
                      style: text.labelSmall,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final names = Column(
      mainAxisSize: MainAxisSize.min,
      children: [for (final part in shown) _PartRow(part)],
    );
    return LayoutBuilder(
      builder: (context, box) =>
          MediaQuery.textScalerOf(context).scale(1) > 1.15 || box.maxWidth < 280
              ? Column(
                  spacing: AppSpacing.lg,
                  children: [ring, names],
                )
              : Row(
                  spacing: AppSpacing.lg,
                  children: [ring, Expanded(child: names)],
                ),
    );
  }
}

/// A colour, its name, and how many.
class _PartRow extends StatelessWidget {
  const _PartRow(this.part);

  final ChartPart part;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: AppTheme.shape(AppSpacing.radiusSm),
          onTap: part.onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: part.onTap == null ? 32 : AppSpacing.touchTarget,
            ),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                _Swatch(part.color),
                Expanded(
                  child: Text(
                    part.label,
                    style: text.bodyMedium,
                  ),
                ),
                Text(part.shown, style: text.titleMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: ShapeDecoration(color: color, shape: AppTheme.shape(4)),
        child: const SizedBox.square(dimension: 12),
      );
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.parts, this.grown);

  final List<ChartPart> parts;
  final double grown;

  static const _width = 13.0;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(_width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _width;
    final sum = parts.fold(0.0, (s, p) => s + p.value);
    if (sum <= 0) {
      canvas.drawOval(rect, paint..color = AppColors.surfaceSunken);
      return;
    }
    // Two pixels of white between neighbours.
    final gap = parts.length < 2 ? 0.0 : 3 / (rect.width / 2);
    var from = -math.pi / 2;
    for (final part in parts) {
      final sweep = math.pi * 2 * part.value / sum * grown;
      canvas.drawArc(
        rect,
        from + gap / 2,
        math.max(0.02, sweep - gap),
        false,
        paint..color = part.color,
      );
      from += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.parts != parts || old.grown != grown;
}

/// Things ranked by size, longest first, each with its number.
class RankBars extends StatelessWidget {
  const RankBars({super.key, required this.parts, this.leading});

  final List<ChartPart> parts;

  /// Such as a face, before each name.
  final Widget Function(int index)? leading;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final most = parts.fold(0.0, (m, p) => math.max(m, p.value));
    return Column(
      children: [
        for (final (i, part) in parts.indexed)
          MergeSemantics(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: AppTheme.shape(AppSpacing.radiusSm),
                onTap: part.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    spacing: AppSpacing.lg,
                    children: [
                      if (leading != null) leading!(i),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpacing.sm,
                          children: [
                            Row(
                              spacing: AppSpacing.lg,
                              children: [
                                Expanded(
                                  child: Text(
                                    part.label,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.titleSmall,
                                  ),
                                ),
                                Text(part.shown, style: text.titleSmall),
                              ],
                            ),
                            _Bar(
                              share: most == 0 ? 0 : part.value / most,
                              color: part.color,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.share, required this.color});

  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 8,
        child: _Grow(
          to: share,
          builder: (value) => Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: math.max(value, 0.012),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: AppTheme.shape(5),
                  color: color,
                ),
              ),
            ),
          ),
        ),
      );
}

/// One whole bar cut into its parts, with each part named below.
class ShareBar extends StatelessWidget {
  const ShareBar({super.key, required this.parts});

  final List<ChartPart> parts;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final shown = [
      for (final part in parts)
        if (part.value > 0) part,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        SizedBox(
          height: 16,
          child: Row(
            spacing: 2,
            children: [
              for (final part in shown)
                Expanded(
                  flex: math.max(1, (part.value * 100).round()),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: part.color,
                      shape: AppTheme.shape(5),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.sm,
          children: [
            for (final part in shown)
              MergeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.sm,
                  children: [
                    _Swatch(part.color),
                    Flexible(child: Text(part.label, style: text.bodyMedium)),
                    Text(part.shown, style: text.titleSmall),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Counts side by side, such as month by month. Several [series] stand next to
/// each other in one column.
class ColumnChart extends StatelessWidget {
  const ColumnChart({
    super.key,
    required this.labels,
    required this.series,
    this.names = const [],
    this.colors = const [AppColors.chart1],
    this.write,
    this.height = 84,
    this.onTap,
  });

  final List<String> labels;

  /// One list for each colour, each as long as [labels].
  final List<List<double>> series;

  /// What each colour is. Needed when there is more than one.
  final List<String> names;
  final List<Color> colors;

  /// How a value is written over its column. Left out for a whole number.
  final String Function(double value)? write;
  final double height;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final most = series.expand((s) => s).fold(0.0, math.max);
    final under = MediaQuery.textScalerOf(context)
        .scale((text.labelSmall?.fontSize ?? 12) * 1.7);
    String shown(double v) => write?.call(v) ?? '${v.round()}';

    Widget column(int s, int i) {
      final value = series[s][i];
      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (value > 0 && series.length == 1)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  shown(value),
                  softWrap: false,
                  style: text.labelMedium,
                ),
              ),
            const SizedBox(height: AppSpacing.xs),
            _Grow(
              to: most == 0 ? 0 : value / most,
              builder: (share) => Container(
                height: math.max(4, height * share),
                constraints: const BoxConstraints(maxWidth: 34),
                decoration: ShapeDecoration(
                  shape: AppTheme.shape(math.min(8, 2 + height * share / 4)),
                  color: value == 0 ? AppColors.hairline : colors[s],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (series.length > 1)
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              for (var s = 0; s < series.length; s++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.sm,
                  children: [
                    _Swatch(colors[s]),
                    Flexible(child: Text(names[s], style: text.bodyMedium)),
                  ],
                ),
            ],
          ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Semantics(
                    button: onTap != null,
                    label: [
                      labels[i],
                      for (var s = 0; s < series.length; s++)
                        [
                          if (names.isNotEmpty) names[s],
                          shown(series[s][i]),
                        ].join(' '),
                    ].join(', '),
                    excludeSemantics: true,
                    onTap: onTap == null ? null : () => onTap!(i),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onTap == null ? null : () => onTap!(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // Side by side, each column is too narrow for its
                          // figure. Over both there is room for all of them.
                          if (series.length > 1)
                            for (var s = 0; s < series.length; s++)
                              if (series[s][i] > 0)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    shown(series[s][i]),
                                    softWrap: false,
                                    style: text.labelMedium?.copyWith(
                                      color: Color.lerp(
                                        colors[s],
                                        AppColors.ink,
                                        0.25,
                                      ),
                                    ),
                                  ),
                                ),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: series.length > 1 && most > 0
                                  ? 0
                                  : height + 24,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              spacing: 2,
                              children: [
                                for (var s = 0; s < series.length; s++)
                                  column(s, i),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          // One height for all, so the columns stand on one
                          // line whatever a label had to shrink to.
                          SizedBox(
                            height: under,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                labels[i],
                                softWrap: false,
                                style: text.labelSmall,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
