import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/utils/acres_format.dart';
import '../../../shared/utils/india_map.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/choice_row.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import 'india_farm_map.dart';

/// Where the farms are: the map, a choice of states, and the farms in it.
class FarmsByStateScreen extends ConsumerStatefulWidget {
  const FarmsByStateScreen({super.key});

  @override
  ConsumerState<FarmsByStateScreen> createState() => _FarmsByStateScreenState();
}

class _FarmsByStateScreenState extends ConsumerState<FarmsByStateScreen> {
  static const _everywhere = '';

  /// [_everywhere], a state, or null for farms whose place is not known.
  String? _state = _everywhere;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(farmsProvider.notifier).ensure());
    });
  }

  Future<void> _refresh() => ref.read(farmsProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(farmsProvider);
    final farms = saved.data;
    final map = ref.watch(indiaMapProvider).valueOrNull;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground(
        header: PageHeader(
          leading: const BackButton(),
          title: l10n.farmsByState,
          subtitle:
              farms == null ? null : l10n.assignedFarmsCount(farms.length),
        ),
        child: farms == null
            ? saved.error != null
                ? ShineEmptyState.error(
                    context: context,
                    message: formatApiError(saved.error!),
                    error: saved.error,
                    onRetry: _refresh,
                  )
                : const _Skeleton()
            : map == null
                ? const _Skeleton()
                : QuietRefresh(
                    onRefresh: _refresh,
                    child: _page(map, farms),
                  ),
      ),
    );
  }

  Widget _page(IndiaMap map, List<Farm> all) {
    final l10n = context.l10n;
    final groups = map.group(all);
    final farms = _state == _everywhere
        ? all
        : groups.where((g) => g.$1 == _state).firstOrNull?.$2 ?? const [];
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child:
              SavedNotice(saved: ref.watch(farmsProvider), onRetry: _refresh),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: ShineCard(
              padding: EdgeInsets.zero,
              child: SizedBox(
                height: _mapHeight(context),
                child: IndiaFarmMap(
                  map: map,
                  groups: groups,
                  selected: _state == _everywhere ? null : _state,
                  onSelected: (state) =>
                      setState(() => _state = state ?? _everywhere),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            child: ChoiceRow<String?>(
              values: [_everywhere, for (final (state, _) in groups) state],
              selected: _state,
              label: (state) => state == _everywhere
                  ? l10n.all
                  : '${state ?? l10n.placeUnknown} '
                      '${groups.firstWhere((g) => g.$1 == state).$2.length}',
              onSelected: (state) => setState(() => _state = state),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
          sliver: SliverList.builder(
            itemCount: farms.length,
            itemBuilder: (context, i) {
              final farm = farms[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: RowGroup(
                  children: [
                    FarmRow(
                      id: farm.id,
                      name: farm.name,
                      farm: farm,
                      line: farm.location,
                      trailing: farm.totalAcres > 0
                          ? l10n.acresLabel(formatAcres(farm.totalAcres))
                          : '',
                      onTouch: () => preloadFarm(ref, farm.id),
                      onTap: () => unawaited(
                        context.push(
                          AppRoutes.farmDetail.replaceFirst(':id', farm.id),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Tall enough to touch a state, and the farms below still show.
double _mapHeight(BuildContext context) =>
    (MediaQuery.sizeOf(context).height * 0.45).clamp(240, 420);

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => ShineShimmer(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          children: [
            SkeletonBone(
              height: _mapHeight(context),
              radius: AppSpacing.radiusLg,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SkeletonBone(height: 48, radius: AppSpacing.radiusMd),
            const SizedBox(height: AppSpacing.lg),
            for (var i = 0; i < 3; i++) ...const [
              SkeletonBone(height: 72, radius: AppSpacing.radiusLg),
              SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      );
}
