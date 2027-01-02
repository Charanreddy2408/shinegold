import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/sliver_row_group.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../search/search_match.dart';
import '../executives/executives_screen.dart';
import 'farmer_sheet.dart';

/// Everyone whose farm is with Shine Gold.
class FarmersScreen extends ConsumerStatefulWidget {
  const FarmersScreen({super.key});

  @override
  ConsumerState<FarmersScreen> createState() => _FarmersScreenState();
}

class _FarmersScreenState extends ConsumerState<FarmersScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(farmersProvider.notifier).ensure());
      unawaited(ref.read(farmsProvider.notifier).ensure());
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() => Future.wait([
        ref.read(farmersProvider.notifier).refresh(),
        ref.read(farmsProvider.notifier).refresh(),
      ]);

  /// Farmers whose name, number, farm or place answers the search.
  List<Farmer> _found(List<Farmer> all, List<Farm> farms) {
    final query = _search.text.trim();
    if (query.isEmpty) return all;
    return [
      for (final farmer in all)
        if (matchesPhone(query, farmer.mobile) ||
            matchScore(
                  query,
                  [
                    farmer.name,
                    for (final farm in farmsOfFarmer(farmer, farms))
                      '${farm.name} ${farm.location}',
                  ].join(' '),
                ) >
                0)
          farmer,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(farmersProvider);
    final all = saved.data ?? const <Farmer>[];
    final farms = ref.watch(farmsProvider).data ?? const <Farm>[];
    final shown = _found(all, farms);
    Widget fill(Widget child) =>
        SliverFillRemaining(hasScrollBody: false, child: child);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground(
        header: PageHeader(
          leading: const BackButton(),
          title: l10n.farmers,
          subtitle: saved.caption(
              loading: l10n.loading, loaded: l10n.farmerCount(all.length)),
        ),
        child: QuietRefresh(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: SavedNotice(saved: saved, onRetry: _refresh),
              ),
              if (saved.isFirstLoad || all.isNotEmpty)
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
                      hint: l10n.searchFarmersFarms,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
              if (saved.isFirstLoad)
                const SliverToBoxAdapter(child: PeopleSkeleton())
              else if (saved.data == null)
                fill(
                  ShineEmptyState.error(
                    context: context,
                    message: formatApiError(saved.error!),
                    error: saved.error,
                    onRetry: _refresh,
                  ),
                )
              else if (all.isEmpty)
                fill(
                  ShineEmptyState(
                    icon: Icons.agriculture_rounded,
                    title: l10n.noFarmers,
                    subtitle: l10n.onboardedFarmersAppear,
                  ),
                )
              else if (shown.isEmpty)
                fill(
                  ShineEmptyState(
                    icon: Icons.search_off_rounded,
                    title: l10n.noMatches,
                    subtitle: l10n.tryDifferentSearch,
                  ),
                )
              else
                SliverRowGroup(
                  itemCount: shown.length,
                  itemBuilder: (context, i) => _FarmerRow(farmer: shown[i]),
                ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AppSpacing.xxxl),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FarmerRow extends StatelessWidget {
  const _FarmerRow({required this.farmer});

  final Farmer farmer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = farmer.name.trim();
    return ListTile(
      minTileHeight: 72,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 0,
      ),
      horizontalTitleGap: AppSpacing.lg,
      leading: UserAvatar(name: name, photoUrl: farmer.photoUrl),
      title: Text(
        name.isEmpty ? farmer.mobile : name,
        style: text.titleMedium,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [
          if (name.isNotEmpty) farmer.mobile,
          if (farmer.farmsCount > 0)
            context.l10n.assignedFarmsCount(farmer.farmsCount),
        ].join(' · '),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => unawaited(showFarmerSheet(context, farmer)),
    );
  }
}
