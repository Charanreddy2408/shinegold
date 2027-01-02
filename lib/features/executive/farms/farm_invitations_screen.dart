import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/visit_form.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/utils/distance_format.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_card.dart';
import '../../../shared/widgets/farm_mark.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_toast.dart';

/// Farms nearby that no one looks after yet, ready to be taken on.
class FarmInvitationsScreen extends ConsumerStatefulWidget {
  const FarmInvitationsScreen({super.key});

  @override
  ConsumerState<FarmInvitationsScreen> createState() =>
      _FarmInvitationsScreenState();
}

class _FarmInvitationsScreenState extends ConsumerState<FarmInvitationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(locationProvider.notifier).requestLocation());
      unawaited(ref.read(farmInvitationsProvider.notifier).ensure());
    });
  }

  Future<void> _refresh() =>
      ref.read(farmInvitationsProvider.notifier).refresh();

  /// The card leaves at once. If the server says no, it comes back and the
  /// message says why.
  Future<void> _accept(FarmInvitation farm) async {
    final l10n = context.l10n;
    try {
      await ref.read(farmInvitationsProvider.notifier).change(
            apply: (all) => [
              for (final f in all)
                if (f.id != farm.id) f,
            ],
            send: () async {
              await ref
                  .read(farmRepositoryProvider)
                  .acceptFarmInvitation(farm.id);
              if (!mounted) return;
              showShineToast(context, l10n.farmAddedToYours(farm.name));
            },
          );
      if (mounted) bumpAppRefresh(ref);
    } catch (e) {
      if (!mounted) return;
      showShineToast(
        context,
        l10n.farmNotAccepted(farm.name, formatApiError(e)),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(farmInvitationsProvider);
    final farms = saved.data;

    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          title: l10n.nearbyFarms,
          subtitle: farms == null
              ? (saved.error == null ? l10n.loading : null)
              : l10n.unassignedFarmsWithinKm(farms.length),
          leading: const BackButton(),
        ),
        child: QuietRefresh(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: SavedNotice(saved: saved, onRetry: _refresh),
              ),
              if (farms == null && saved.error != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ShineEmptyState.error(
                    context: context,
                    message: formatApiError(saved.error!),
                    error: saved.error,
                    onRetry: _refresh,
                  ),
                )
              else if (farms != null && farms.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: ShineEmptyState(
                    icon: Icons.explore_off_rounded,
                    title: l10n.noNearbyInvitations,
                    subtitle: l10n.unassignedFarmsDescription,
                    action: ShineSecondaryButton(
                      label: l10n.refresh,
                      onPressed: _refresh,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xxxl,
                  ),
                  sliver: SliverList.builder(
                    itemCount: farms?.length ?? 4,
                    itemBuilder: (context, index) {
                      if (farms == null) return const FarmCardSkeleton();
                      final farm = farms[index];
                      return _InvitationCard(
                        key: ValueKey(farm.id),
                        farm: farm,
                        onAccept: () => _accept(farm),
                        onTouch: () => preloadFarm(ref, farm.id),
                        onTap: () => unawaited(
                          context.push(
                            AppRoutes.farmDetail.replaceFirst(':id', farm.id),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({
    super.key,
    required this.farm,
    required this.onAccept,
    required this.onTap,
    required this.onTouch,
  });

  final FarmInvitation farm;
  final VoidCallback onAccept;
  final VoidCallback onTap;
  final VoidCallback onTouch;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final lines = [
      farm.farmerName ?? '',
      farm.locationAddress ?? '',
      if (farm.distanceKm != null)
        l10n.kmAway(formatKm(farm.distanceKm!)),
    ].where((s) => s.trim().isNotEmpty);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Listener(
        onPointerDown: (_) => onTouch(),
        child: ShineCard(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FarmMark(farmId: farm.id, name: farm.name),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          farm.name,
                          style: text.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        for (final line in lines)
                          Text(
                            line,
                            style: text.bodyMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              ShineSecondaryButton(
                label: l10n.acceptAssignment,
                icon: Icons.check_rounded,
                onPressed: onAccept,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
