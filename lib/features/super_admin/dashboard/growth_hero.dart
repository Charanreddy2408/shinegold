import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/executive.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/sky_tabs.dart';
import '../../../shared/widgets/stat_tile.dart';
import '../../../shared/widgets/trend_chart.dart';

/// What the line can show.
enum _Reading {
  visits,
  farms,
  farmers,
  acres;

  double of(DashboardStats stats) => switch (this) {
        visits => stats.totalVisits.toDouble(),
        farms => stats.totalFarms.toDouble(),
        farmers => stats.farmersOnboarded.toDouble(),
        acres => stats.totalAcres,
      };

  String write(double value) =>
      this == acres ? formatAcres(value) : '${value.round()}';

  /// Short, for its button.
  String name(AppLocalizations l10n) => switch (this) {
        visits => l10n.navVisits,
        farms => l10n.navFarms,
        farmers => l10n.farmers,
        acres => l10n.acres,
      };

  /// What the big number counts.
  String whole(AppLocalizations l10n) => switch (this) {
        visits => l10n.finishedVisits,
        acres => l10n.totalAcres,
        _ => name(l10n),
      };
}

/// The company's biggest numbers and how they grew. Pick a reading, pick how
/// far back, and slide along the line.
class GrowthHero extends ConsumerStatefulWidget {
  const GrowthHero({super.key});

  @override
  ConsumerState<GrowthHero> createState() => _GrowthHeroState();
}

class _GrowthHeroState extends ConsumerState<GrowthHero> {
  _Reading _reading = _Reading.visits;
  TrendSpan _span = TrendSpan.weeks;

  /// Null for the newest week or month.
  int? _at;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    if (mounted)
      unawaited(ref.read(adminTrendProvider(_span).notifier).ensure());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final stats = ref.watch(adminStatsProvider).data;
    final trend = ref.watch(adminTrendProvider(_span));
    final points = trend.data;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkyTabs<_Reading>(
            values: _Reading.values,
            selected: _reading,
            label: (r) => r.name(l10n),
            onSelected: (r) => setState(() => _reading = r),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: AppSpacing.lg,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (stats == null)
                            Text('', style: text.displayLarge)
                          else
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: CountUp(
                                key: ValueKey(_reading),
                                value: _reading.of(stats),
                                write: _reading.write,
                                style: text.displayLarge,
                              ),
                            ),
                          Text(_reading.whole(l10n), style: text.bodyLarge),
                        ],
                      ),
                    ),
                    if (points != null && points.isNotEmpty)
                      Expanded(child: _chosen(points)),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (points != null && points.isNotEmpty)
                  _line(points)
                else if (trend.error != null)
                  SizedBox(
                    height: 132,
                    child: Center(
                      child: TextButton.icon(
                        onPressed: ref
                            .read(adminTrendProvider(_span).notifier)
                            .refresh,
                        icon: const Padding(
                          padding: EdgeInsets.only(top: 3),
                          child: Icon(Icons.refresh_rounded),
                        ),
                        label: Text(l10n.retry),
                      ),
                    ),
                  )
                else
                  const ShineShimmer(child: _LineSkeleton()),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SkyTabs<TrendSpan>(
            values: TrendSpan.values,
            selected: _span,
            quiet: true,
            label: (s) => s == TrendSpan.weeks
                ? l10n.weeksCount(s.count)
                : l10n.monthsCount(s.count),
            onSelected: (s) {
              setState(() {
                _span = s;
                _at = null;
              });
              _load();
            },
          ),
        ],
      ),
    );
  }

  int _index(List<TrendPoint> points) =>
      (_at ?? points.length - 1).clamp(0, points.length - 1);

  String get _locale => Localizations.localeOf(context).toLanguageTag();

  /// The week or month under the finger.
  Widget _chosen(List<TrendPoint> points) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final i = _index(points);
    final start = points[i].start;
    final when = switch (_span) {
      TrendSpan.weeks => i == points.length - 1
          ? l10n.thisWeek
          : l10n.weekFrom(DateFormat.MMMd(_locale).format(start)),
      TrendSpan.months => i == points.length - 1
          ? l10n.thisMonth
          : DateFormat.MMMM(_locale).format(start),
    };
    final added = _reading.of(points[i].added);
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${added > 0 ? '+' : ''}${_reading.write(added)}',
            style: text.headlineMedium?.copyWith(color: AppColors.leaf),
          ),
          Text(when, textAlign: TextAlign.end, style: text.bodyMedium),
        ],
      ),
    );
  }

  Widget _line(List<TrendPoint> points) {
    final format = _span == TrendSpan.weeks
        ? DateFormat.MMMd(_locale)
        : DateFormat.MMM(_locale);
    final labels = [for (final p in points) format.format(p.start)];
    final values = [for (final p in points) _reading.of(p.added)];
    return TrendChart(
      values: values,
      labels: labels,
      selected: _index(points),
      onSelected: (i) => setState(() => _at = i),
      semanticLabel: [
        _reading.whole(context.l10n),
        for (final (i, value) in values.indexed)
          '${labels[i]} ${_reading.write(value)}',
      ].join(', '),
    );
  }
}

class _LineSkeleton extends StatelessWidget {
  const _LineSkeleton();

  @override
  Widget build(BuildContext context) => const Opacity(
        opacity: 0.55,
        child: SkeletonBone(height: 132, radius: AppSpacing.radiusMd),
      );
}
