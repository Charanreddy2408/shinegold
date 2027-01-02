import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/back_home_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/enum_l10n.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/list_search.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/search_wider.dart';
import '../../../shared/widgets/shine_bottom_nav.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../search/search_match.dart';

/// When each farm is ready, month by month. Read from the saved farms, so
/// changing month never waits.
class HarvestsScreen extends ConsumerStatefulWidget {
  const HarvestsScreen({super.key});

  @override
  ConsumerState<HarvestsScreen> createState() => _HarvestsScreenState();
}

class _HarvestsScreenState extends ConsumerState<HarvestsScreen> {
  static final _first = DateTime(2020);
  static final _last = DateTime(2035, 12, 31);

  final _search = TextEditingController();
  final _scroll = ScrollController();
  DateTime _month = DateUtils.dateOnly(DateTime.now());

  /// Null while the whole month is listed.
  DateTime? _day;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(farmsProvider.notifier).ensure());
      _openAsked();
    });
  }

  /// The month that was tapped on the dashboard, all of it.
  void _openAsked() {
    final asked = ref.read(harvestMonthProvider);
    if (asked == null) return;
    ref.read(harvestMonthProvider.notifier).state = null;
    _search.clear();
    _show(asked.month);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() => ref.read(farmsProvider.notifier).refresh();

  void _show(DateTime month) {
    if (month.isBefore(_first) || month.isAfter(_last)) return;
    setState(() {
      _month = month;
      _day = null;
    });
  }

  /// This month again, all of it.
  void _clear() {
    _search.clear();
    _show(DateUtils.dateOnly(DateTime.now()));
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(backHomeProvider, (_, __) => _clear())
      ..listen(harvestMonthProvider, (_, asked) {
        if (asked != null) _openAsked();
      });
    final l10n = context.l10n;
    final saved = ref.watch(farmsProvider);
    final farms = [
      for (final f in saved.data ?? const <Farm>[])
        if (f.hasHarvestDate) f,
    ]..sort((a, b) => a.harvestDate.compareTo(b.harvestDate));

    return AppBackground(
      header: PageHeader(
        title: l10n.navHarvests,
        subtitle: saved.caption(
            loading: l10n.loading, loaded: l10n.harvestCount(farms.length)),
      ),
      child: QuietRefresh(
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: SavedNotice(saved: saved, onRetry: _refresh),
            ),
            ..._body(saved.isFirstLoad, saved.error, farms),
            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.xxxl),
            ),
            const SliverToBoxAdapter(child: BarSpace()),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(bool loading, Object? error, List<Farm> farms) {
    final l10n = context.l10n;
    Widget fill(Widget child) =>
        SliverFillRemaining(hasScrollBody: false, child: child);

    if (loading) return const [SliverToBoxAdapter(child: _Skeleton())];
    if (farms.isEmpty) {
      return [
        fill(
          error != null && ref.read(farmsProvider).data == null
              ? ShineEmptyState.error(
                  context: context,
                  message: formatApiError(error),
                  error: error,
                  onRetry: _refresh,
                )
              : ShineEmptyState(
                  icon: Icons.calendar_month_rounded,
                  title: l10n.noHarvestDatesYet,
                  subtitle: l10n.harvestDatesHint,
                ),
        ),
      ];
    }

    // A search looks through every month, so the calendar steps aside.
    final searching = _search.text.trim().isNotEmpty;
    final shown = searching
        ? [
            for (final f in farms)
              if (matchesPhone(_search.text, f.farmer.mobile) ||
                  matchesListSearch(
                    _search.text,
                    [f.name, f.crop, f.farmer.name, f.location],
                  ))
                f,
          ]
        : [
            for (final f in farms)
              if (_day != null
                  ? DateUtils.isSameDay(f.harvestDate, _day)
                  : DateUtils.isSameMonth(f.harvestDate, _month))
                f,
          ];
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: ShineSearchBar(
            controller: _search,
            hint: l10n.searchInHarvests,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ),
      if (!searching) SliverToBoxAdapter(child: _calendar(farms)),
      if (shown.isEmpty)
        SliverToBoxAdapter(child: _nothing(farms, searching: searching))
      else
        ..._days(shown),
      if (_day != null && !searching)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              0,
            ),
            child: ShineSecondaryButton(
              label: l10n.showWholeMonth,
              onPressed: () => setState(() => _day = null),
            ),
          ),
        ),
    ];
  }

  List<Widget> _days(List<Farm> farms) {
    final l10n = context.l10n;
    final days = <List<Farm>>[];
    for (final farm in farms) {
      days.isNotEmpty &&
              DateUtils.isSameDay(days.last.first.harvestDate, farm.harvestDate)
          ? days.last.add(farm)
          : days.add([farm]);
    }
    return [
      SliverList.builder(
        itemCount: days.length,
        itemBuilder: (context, i) {
          final date = days[i].first.harvestDate;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                title: shortDay(context, date),
                subtitle: harvestCountdown(context, date),
              ),
              RowGroup(
                children: [
                  for (final farm in days[i])
                    FarmRow(
                      id: farm.id,
                      name: farm.name,
                      farm: farm,
                      line: [
                        farm.crop,
                        harvestTypeText(l10n, farm.harvestType),
                      ].where((part) => part.isNotEmpty).join(' · '),
                      onTouch: () => preloadFarm(ref, farm.id),
                      onTap: () => unawaited(
                        context.push(
                          AppRoutes.farmDetail.replaceFirst(':id', farm.id),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ];
  }

  Widget _nothing(List<Farm> farms, {required bool searching}) {
    final l10n = context.l10n;
    final from = _day ?? DateTime(_month.year, _month.month);
    final next = farms
        .where((f) => f.harvestDate.isAfter(from))
        .firstOrNull
        ?.harvestDate;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: searching
          ? ShineEmptyState(
              icon: Icons.search_off_rounded,
              title: l10n.noMatches,
              subtitle: l10n.tryDifferentSearch,
              action: SearchWider(query: _search.text),
            )
          : ShineEmptyState(
              icon: Icons.event_available_rounded,
              title: _day != null
                  ? l10n.noHarvestThisDay
                  : l10n.noHarvestThisMonth,
              action: next == null || _day != null
                  ? null
                  : ShineSecondaryButton(
                      label: l10n.nextHarvestOn(shortDay(context, next)),
                      onPressed: () => _show(DateUtils.dateOnly(next)),
                    ),
            ),
    );
  }

  Widget _calendar(List<Farm> farms) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final counts = <DateTime, int>{};
    for (final farm in farms) {
      final day = DateUtils.dateOnly(farm.harvestDate);
      counts[day] = (counts[day] ?? 0) + 1;
    }
    final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
    final weekday = text.labelMedium?.copyWith(color: AppColors.textSecondary);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ShineCard(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: l10n.previousMonth,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () =>
                      _show(DateTime(_month.year, _month.month - 1)),
                ),
                Expanded(
                  child: Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      DateFormat.yMMMM(locale).format(_month),
                      textAlign: TextAlign.center,
                      style: text.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.nextMonth,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () =>
                      _show(DateTime(_month.year, _month.month + 1)),
                ),
              ],
            ),
            TableCalendar<void>(
              locale: locale,
              firstDay: _first,
              lastDay: _last,
              focusedDay: _month,
              headerVisible: false,
              availableGestures: AvailableGestures.horizontalSwipe,
              pageAnimationEnabled: !AppMotion.reduced(context),
              pageAnimationDuration: AppMotion.quick,
              pageAnimationCurve: AppMotion.easeOut,
              rowHeight: 48,
              daysOfWeekHeight: 28 * scale,
              calendarStyle: const CalendarStyle(outsideDaysVisible: false),
              onPageChanged: (month) {
                if (!DateUtils.isSameMonth(month, _month)) _show(month);
              },
              onDaySelected: (day, _) {
                final date = DateUtils.dateOnly(day.toLocal());
                if (!DateUtils.isSameMonth(date, _month)) return _show(date);
                setState(() {
                  _day = DateUtils.isSameDay(date, _day) ? null : date;
                });
              },
              calendarBuilders: CalendarBuilders(
                // Long day names stay one size and never wrap.
                dowBuilder: (context, day) => ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        DateFormat.E(locale).format(day),
                        style: weekday,
                        textScaler: TextScaler.noScaling,
                      ),
                    ),
                  ),
                ),
                prioritizedBuilder: (context, day, focused) {
                  final date = DateTime(day.year, day.month, day.day);
                  // Empty to the eye, but a screen reader still stops here: it
                  // names the day, and a tap goes to its month.
                  if (!DateUtils.isSameMonth(day, focused)) {
                    return Semantics(
                      button: true,
                      label: shortDay(context, date),
                      child: const SizedBox.expand(),
                    );
                  }
                  return _Day(
                    date: date,
                    count: counts[date] ?? 0,
                    selected: DateUtils.isSameDay(date, _day),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One day: yellow when something is ready, ringed when it is today, green
/// when it is the chosen one.
class _Day extends StatelessWidget {
  const _Day({
    required this.date,
    required this.count,
    required this.selected,
  });

  final DateTime date;
  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.isSameDay(date, DateTime.now());
    final l10n = context.l10n;
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: [
        shortDay(context, date),
        if (today) l10n.today,
        if (count > 0) l10n.harvestCount(count),
      ].join(', '),
      child: Center(
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: selected
                ? AppColors.leaf
                : count > 0
                    ? AppColors.sun
                    : null,
            shape: CircleBorder(
              side: today && !selected
                  ? const BorderSide(color: AppColors.leaf, width: 2)
                  : BorderSide.none,
            ),
          ),
          child: Text(
            '${date.day}',
            // The circle is a fixed size, so the number stops growing in time.
            textScaler:
                MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: selected
                      ? Colors.white
                      : count > 0 || today
                          ? AppColors.ink
                          : AppColors.textSecondary,
                ),
          ),
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => const ShineShimmer(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            children: [
              SizedBox(height: AppSpacing.sm),
              SkeletonBone(height: 56, radius: AppSpacing.radiusMd),
              SizedBox(height: AppSpacing.lg),
              SkeletonBone(height: 336, radius: AppSpacing.radiusLg),
              SizedBox(height: AppSpacing.xxl),
              SkeletonBone(height: 144, radius: AppSpacing.radiusLg),
            ],
          ),
        ),
      );
}
