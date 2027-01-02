import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../data/models/visit_form.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../procurement/widgets/pickup_section.dart';
import '../../store/widgets/store_section.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/mobile_number.dart';
import '../../../shared/utils/open_maps.dart';
import '../../../shared/widgets/aadhar_number_text.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_map_preview.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/link_row.dart';
import '../../../shared/widgets/photo_gallery.dart';
import '../../../shared/widgets/quick_action.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/weather_art.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../super_admin/farms/admin_farm_assign_sheet.dart';
import 'farm_identity.dart';
import 'farmer_login_sheet.dart';
import 'harvest_card.dart';
import 'harvest_date_sheet.dart';
import 'visit_log_row.dart';

/// Everything about one farm: which one it is, how to reach it, and what it
/// needs next.
class FarmDetailScreen extends ConsumerStatefulWidget {
  const FarmDetailScreen({super.key, required this.farmId});

  final String farmId;

  @override
  ConsumerState<FarmDetailScreen> createState() => _FarmDetailScreenState();
}

class _FarmDetailScreenState extends ConsumerState<FarmDetailScreen> {
  static const _visitsShown = 5;

  bool _allVisits = false;

  String get _id => widget.farmId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(farmProvider(_id).notifier).ensure());
      unawaited(ref.read(harvestHistoryProvider(_id).notifier).ensure());
    });
  }

  Future<void> _refresh() => Future.wait([
        ref.read(farmProvider(_id).notifier).refresh(),
        ref.read(harvestHistoryProvider(_id).notifier).refresh(),
      ]);

  Future<void> _editHarvest(Farm farm) async {
    final change = await showHarvestDateSheet(context, farm);
    if (change == null || !mounted) return;
    final before = farm.hasHarvestDate ? farm.harvestDate : null;
    await _saveHarvest(
      change,
      undo: before == null ? null : (date: before, reason: null),
    );
  }

  /// Shows the new date at once. A refusal brings the old one back.
  Future<void> _saveHarvest(HarvestChange change, {HarvestChange? undo}) async {
    final l10n = context.l10n;
    try {
      await ref.read(farmProvider(_id).notifier).change(
            apply: (farm) => farm?.copyWith(harvestDate: change.date),
            send: () async {
              await ref.read(farmRepositoryProvider).updateHarvestDate(
                    _id,
                    harvestDate: change.date,
                    reason: change.reason,
                  );
              if (!mounted) return;
              showShineToast(
                context,
                l10n.harvestDateUpdated,
                onUndo: undo == null
                    ? null
                    : () => unawaited(_saveHarvest(undo)),
              );
            },
          );
      if (mounted) bumpAppRefresh(ref);
    } catch (e) {
      if (!mounted) return;
      showShineToast(
        context,
        l10n.harvestDateNotSaved(formatApiError(e)),
        isError: true,
      );
    }
  }

  Future<void> _assign(Farm farm) async {
    final team = await showAdminFarmAssignSheet(context, farm);
    if (team == null || !mounted) return;
    await _saveTeam(team, undo: farm.team);
  }

  /// Shows the new team at once. A refusal brings the old one back.
  Future<void> _saveTeam(
    List<AssignedExecutive> team, {
    List<AssignedExecutive>? undo,
  }) async {
    final l10n = context.l10n;
    try {
      await ref.read(farmProvider(_id).notifier).change(
            apply: (farm) => farm?.copyWith(assignedExecutives: team),
            send: () async {
              await ref.read(farmRepositoryProvider).assignFarmExecutives(
                    _id,
                    executiveIds: [for (final e in team) e.id],
                    mode: 'replace',
                  );
              if (!mounted) return;
              showShineToast(
                context,
                l10n.executivesUpdated,
                onUndo:
                    undo == null ? null : () => unawaited(_saveTeam(undo)),
              );
            },
          );
      if (mounted) bumpAppRefresh(ref);
    } catch (e) {
      if (!mounted) return;
      showShineToast(
        context,
        l10n.executivesNotSaved(formatApiError(e)),
        isError: true,
      );
    }
  }

  Future<void> _startVisit() async {
    unawaited(HapticFeedback.lightImpact());
    final done = await context.push<bool>(
      AppRoutes.checkin.replaceFirst(':farmId', _id),
    );
    if (done == true && mounted) unawaited(_refresh());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(farmProvider(_id));
    final notFound = saved.at != null && saved.data == null;
    // The list already knows most of it, so there is something to read while
    // the rest arrives.
    final farm = saved.data ??
        (notFound
            ? null
            : ref.watch(farmsProvider.select(
                (s) => s.data?.where((f) => f.id == _id).firstOrNull,
              )));
    final role = ref.watch(currentUserProvider.select((u) => u?.role));
    final works = role == UserRole.executive || role == UserRole.superAdmin;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground(
        header: PageHeader(
          leading: const BackButton(),
          title: farm?.name ?? l10n.farmDetails,
          subtitle: farm?.location,
        ),
        child: farm != null
            ? QuietRefresh(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(
                    top: AppSpacing.sm,
                    bottom: AppSpacing.xxxl,
                  ),
                  children: _content(
                    farm,
                    whole: saved.data != null,
                    works: works,
                    isAdmin: role == UserRole.superAdmin,
                  ),
                ),
              )
            : notFound
                ? ShineEmptyState(
                    icon: Icons.search_off_rounded,
                    weather: Weather.lost,
                    title: l10n.farmNotFound,
                    action: ShineSecondaryButton(
                      label: l10n.goHome,
                      onPressed: () => context.go(AppRoutes.homeFor(role)),
                    ),
                  )
                : saved.error != null
                    ? ShineEmptyState.error(
                        context: context,
                        message: formatApiError(saved.error!),
                        error: saved.error,
                        onRetry: _refresh,
                      )
                    : const _DetailSkeleton(),
      ),
      bottomNavigationBar: farm != null && works && !farm.isInVisitCooldown
          ? BottomAction(
              child: ShinePrimaryButton(
                label: farm.status == FarmVisitStatus.ongoing
                    ? l10n.continueVisit
                    : l10n.startVisitButton,
                icon: Icons.play_arrow_rounded,
                onPressed: _startVisit,
              ),
            )
          : null,
    );
  }

  List<Widget> _content(
    Farm farm, {
    required bool whole,
    required bool works,
    required bool isAdmin,
  }) {
    final l10n = context.l10n;
    final saved = ref.watch(farmProvider(_id));
    final hasPlace = farm.latitude != 0 || farm.longitude != 0;
    final visits = farm.visitLogs;
    final team = [
      for (final e in farm.assignedExecutives)
        if (e.name.trim().isNotEmpty) e.name,
    ];
    if (team.isEmpty && farm.assignedExecutiveName.trim().isNotEmpty) {
      team.add(farm.assignedExecutiveName);
    }

    return [
      SavedNotice(saved: saved, onRetry: _refresh),
      FarmIdentity(farm: farm),
      const SizedBox(height: AppSpacing.lg),
      _Padded(
        child: _FarmerCard(
          farmer: farm.farmer,
          onDirections: hasPlace
              ? () => openDirections(context, farm.latitude, farm.longitude)
              : null,
        ),
      ),
      if (works && whole && tenDigitMobile(farm.farmer.mobile) != null) ...[
        const SizedBox(height: AppSpacing.lg),
        RowGroup(
          children: [
            LinkRow(
              icon: Icons.phone_android_rounded,
              title: l10n.farmerAppLogin,
              line: l10n.farmerAppLoginLine,
              onTap: () => unawaited(showFarmerLoginSheet(context, farm)),
            ),
          ],
        ),
      ],
      SectionHeader(title: l10n.harvest),
      _Padded(
        child: HarvestCard(
          farm: farm,
          history: ref.watch(harvestHistoryProvider(_id)).data ?? const [],
          onEdit: works && whole ? () => _editHarvest(farm) : null,
          canEdit: works,
        ),
      ),
      PickupSection(farmId: _id),
      StoreSection(farmId: _id, farmer: farm.farmer.displayName),
      SectionHeader(title: l10n.navVisits),
      if (!whole)
        const _Padded(child: _VisitsSkeleton())
      else if (visits.isEmpty)
        _Padded(child: Text(l10n.noVisitsRecordedYet))
      else ...[
        RowGroup(
          indent: AppSpacing.lg,
          children: [
            for (final log in _allVisits ? visits : visits.take(_visitsShown))
              VisitLogRow(
                log: log,
                onTap: log.id.isEmpty
                    ? null
                    : () => context.push(
                          AppRoutes.visitDetail.replaceFirst(':id', log.id),
                        ),
              ),
          ],
        ),
        if (!_allVisits && visits.length > _visitsShown)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _allVisits = true),
              child: Text(l10n.showAllCount(visits.length)),
            ),
          ),
      ],
      if (farm.photoUrls.isNotEmpty) ...[
        SectionHeader(title: l10n.photosLabel),
        PhotoStrip(urls: farm.photoUrls),
      ],
      if (hasPlace) ...[
        SectionHeader(title: l10n.mapLabel),
        _Padded(
          child: FarmMapPreview(
            // A map keeps its first position, so new land needs a new one.
            key: ValueKey(farm.boundary.length),
            latitude: farm.latitude,
            longitude: farm.longitude,
            boundary: farm.boundary,
          ),
        ),
      ],
      // An executive alone on a farm already knows who looks after it.
      if (isAdmin || team.length > 1) ...[
        SectionHeader(
          title: l10n.executivesLabel,
          trailing: isAdmin
              ? TextButton(
                  onPressed: () => _assign(farm),
                  child: Text(team.isEmpty ? l10n.assignExecutives : l10n.change),
                )
              : null,
        ),
        if (team.isEmpty)
          _Padded(child: Text(l10n.unassigned))
        else
          RowGroup(
            indent: 72,
            children: [
              for (final name in team)
                ListTile(
                  minTileHeight: 56,
                  leading: UserAvatar(name: name, radius: 20),
                  title: Text(name),
                ),
            ],
          ),
      ],
    ];
  }
}

class _Padded extends StatelessWidget {
  const _Padded({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: child,
      );
}

/// Who farms it, and the three ways to reach them.
class _FarmerCard extends StatelessWidget {
  const _FarmerCard({required this.farmer, required this.onDirections});

  final Farmer farmer;
  final VoidCallback? onDirections;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final name = farmer.name.trim();
    final mobile = farmer.mobile.trim();
    return ShineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UserAvatar(name: name, photoUrl: farmer.photoUrl),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? l10n.farmer : name,
                      style: text.titleMedium,
                    ),
                    Text(
                      mobile.isEmpty ? l10n.noMobileNumber : mobile,
                      style: text.bodyMedium,
                    ),
                    if ((farmer.aadharNumber ?? '').isNotEmpty)
                      AadharNumberText(
                        number: farmer.aadharNumber!,
                        labelBuilder: l10n.aadharLabel,
                        style: text.bodyMedium,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (mobile.isNotEmpty || onDirections != null)
            const SizedBox(height: AppSpacing.lg),
          FarmerContactActions(
            mobile: mobile,
            farmerName: name,
            extra: [
              if (onDirections != null)
                QuickAction(
                  icon: Icons.directions_rounded,
                  label: l10n.directions,
                  onTap: onDirections!,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VisitsSkeleton extends StatelessWidget {
  const _VisitsSkeleton();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ShineShimmer(
      child: ShineCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonLine(style: text.titleMedium, width: 96),
            SkeletonLine(style: text.bodyMedium, width: 160),
          ],
        ),
      ),
    );
  }
}

/// Only seen when a farm is opened without coming from a list, such as from a
/// notification.
class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ShineShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SkeletonBone(
                height: 72,
                width: 72,
                radius: AppSpacing.radiusMd,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(style: text.titleLarge, width: 128),
                    SkeletonLine(style: text.bodyMedium, width: 160),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ShineCard(
            child: Column(
              children: [
                Row(
                  children: [
                    const SkeletonBone(height: 48, width: 48, radius: 24),
                    const SizedBox(width: AppSpacing.lg),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonLine(style: text.titleMedium, width: 128),
                        SkeletonLine(style: text.bodyMedium, width: 112),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  spacing: AppSpacing.sm,
                  children: [
                    for (var i = 0; i < 3; i++)
                      const Expanded(
                        child: SkeletonBone(
                          height: 72,
                          radius: AppSpacing.radiusMd,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
