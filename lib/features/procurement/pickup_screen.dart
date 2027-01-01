import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/pickup.dart';
import '../../shared/motion/unroll.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/procurement_data.dart';
import '../../shared/utils/contact_launcher.dart';
import '../../shared/utils/cramped.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/bottom_action.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/quick_action.dart';
import '../../shared/widgets/saved_notice.dart';
import '../../shared/widgets/setting_row.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_card.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/sky_field.dart';
import '../../shared/widgets/ux_components.dart';
import '../../shared/widgets/weather_art.dart';
import 'pickup_sheets.dart';
import 'widgets/pickup_route.dart';
import 'widgets/pickup_row.dart';
import 'widgets/pickup_slip.dart';
import 'widgets/pickup_words.dart';
import 'widgets/truck_load.dart';

/// One load: where it is on its way, the slip, and the one thing to do next.
/// The farmer sees the same page without the buttons.
class PickupScreen extends ConsumerStatefulWidget {
  const PickupScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends ConsumerState<PickupScreen> {
  /// This page was open before the load was weighed.
  bool _slipIsNew = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(pickupsProvider.notifier).ensure());
    });
  }

  Future<void> _refresh() => ref.read(pickupsProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(pickupsProvider);
    final role = ref.watch(userRoleProvider);
    final pickup =
        saved.data?.where((pickup) => pickup.id == widget.id).firstOrNull;
    if (pickup != null && pickup.weighing == null) _slipIsNew = true;
    final header = PageHeader(
      title: pickup == null || pickup.number.isEmpty
          ? l10n.procurement
          : pickup.number,
      leading: const BackButton(),
    );

    if (pickup == null && !saved.isFirstLoad) {
      return Scaffold(
        body: AppBackground(
          header: header,
          child: saved.data == null
              ? ShineEmptyState.error(
                  context: context,
                  message: formatApiError(saved.error!),
                  error: saved.error,
                  onRetry: _refresh,
                )
              : ShineEmptyState(
                  icon: Icons.local_shipping_rounded,
                  weather: Weather.lost,
                  title: l10n.pickupNotFound,
                  action: ShineSecondaryButton(
                    label: l10n.goHome,
                    onPressed: () => context.go(AppRoutes.homeFor(role)),
                  ),
                ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground.hero(
        header: header,
        onRefresh: _refresh,
        hero: pickup == null ? const HeroSkeleton() : _Hero(pickup),
        sheet: pickup == null
            ? const [_Skeleton()]
            : [
                SavedNotice(saved: saved, onRetry: _refresh),
                if (pickup.refused case (_, final reason)?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: FriendlyErrorBanner(
                      message: l10n.weighingRefused(reason),
                      icon: Icons.error_outline_rounded,
                    ),
                  ),
                ..._content(pickup, isFarmer: role == UserRole.farmer),
              ],
      ),
      bottomNavigationBar:
          pickup == null ? null : _nextStep(pickup, role ?? UserRole.farmer),
    );
  }

  List<Widget> _content(Pickup pickup, {required bool isFarmer}) {
    final l10n = context.l10n;
    final cancelled = pickup.stage == PickupStage.cancelled;
    final signed = pickup.weighing != null;
    return [
      if (!cancelled)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          child: PickupRoute(pickup.stage),
        ),
      if (signed)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Unroll(
            isNew: _slipIsNew,
            child: PickupSlip(pickup: pickup, forFarmer: isFarmer),
          ),
        ),
      if (_storeLine(pickup) case final line?)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: RowGroup(
            indent: SettingRow.indent,
            children: [
              SettingRow(
                icon: Icons.warehouse_rounded,
                color: AppColors.chart3,
                title: '${l10n.stageReceived}: '
                    '${l10n.kgAmount(kilos(pickup.receivedKg!))}',
                value: line,
              ),
            ],
          ),
        ),
      if (!isFarmer) ...[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: ShineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                Text(
                  pickup.farmerName,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                FarmerContactActions(
                  mobile: pickup.farmerMobile,
                  farmerName: pickup.farmerName,
                  extra: [
                    if (signed)
                      QuickAction(
                        icon: Icons.receipt_long_rounded,
                        label: l10n.sendSlip,
                        onTap: () => unawaited(
                          ContactLauncher.whatsappOrSnack(
                            context,
                            pickup.farmerMobile,
                            message: slipMessage(l10n, pickup),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
      RowGroup(
        indent: SettingRow.indent,
        children: [
          SettingRow(
            icon: Icons.event_rounded,
            color: AppColors.chart1,
            title: pickupDay(context, pickup.day),
            value: l10n.aboutKg(kilos(pickup.expectedKg)),
          ),
          SettingRow(
            icon: Icons.location_on_rounded,
            color: AppColors.chart4,
            title: pickup.farmName,
            value: pickup.place,
            onTap: isFarmer
                ? null
                : () => unawaited(
                      context.push(
                        AppRoutes.farmDetail.replaceFirst(':id', pickup.farmId),
                      ),
                    ),
          ),
          if (pickup.executiveName.isNotEmpty)
            SettingRow(
              icon: Icons.badge_rounded,
              color: AppColors.chart5,
              title: pickup.executiveName,
              value: l10n.fieldExecutive,
            ),
          if (pickup.note.isNotEmpty)
            SettingRow(
              icon: Icons.sticky_note_2_rounded,
              color: AppColors.chart2,
              title: l10n.notes,
              value: pickup.note,
            ),
        ],
      ),
      if (!isFarmer && pickup.stage == PickupStage.planned)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg),
          child: Center(
            child: TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              onPressed: () => unawaited(showCancelPickup(context, pickup)),
              child: Text(l10n.cancelPickup),
            ),
          ),
        ),
    ];
  }

  /// What became of the weight on the road.
  String? _storeLine(Pickup pickup) {
    final l10n = context.l10n;
    final there = pickup.receivedKg, here = pickup.weighing?.netKg;
    if (there == null || here == null) return null;
    final away = ((there - here) * 10).round() / 10;
    return away == 0
        ? l10n.storeSame
        : away < 0
            ? l10n.storeLess(kilos(-away))
            : l10n.storeMore(kilos(away));
  }

  Widget? _nextStep(Pickup pickup, UserRole role) {
    final l10n = context.l10n;
    if (role == UserRole.farmer || pickup.isUnsent) return null;
    final (label, icon, go) = switch (pickup.stage) {
      PickupStage.planned => (
          l10n.startWeighing,
          Icons.scale_rounded,
          () => unawaited(context.push(AppRoutes.weighPickup(pickup.id))),
        ),
      PickupStage.weighed => (
          l10n.arrivedAtStore,
          Icons.warehouse_rounded,
          () => unawaited(showArrivedAtStore(context, pickup)),
        ),
      PickupStage.received when role == UserRole.superAdmin => (
          l10n.markPaid,
          Icons.currency_rupee_rounded,
          () => unawaited(showMarkPaid(context, pickup)),
        ),
      _ => (null, null, null),
    };
    return label == null
        ? null
        : BottomAction(
            child: ShinePrimaryButton(label: label, icon: icon, onPressed: go),
          );
  }
}

class _Hero extends StatelessWidget {
  const _Hero(this.pickup);

  final Pickup pickup;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final crates = pickup.weighing?.crates.length ?? 0;
    final (title, line) = switch (pickup.stage) {
      PickupStage.planned => (
          l10n.pickupOnDay(pickupDay(context, pickup.day)),
          '${pickup.farmName} · ${pickup.crop}',
        ),
      PickupStage.weighed => (
          l10n.kgAmount(kilos(pickup.kg)),
          pickup.isUnsent ? l10n.weighingKept : l10n.onItsWay,
        ),
      PickupStage.received => (
          pickup.amount == 0 ? l10n.priceToCome : rupees(pickup.amount),
          l10n.waitingForMoney,
        ),
      PickupStage.paid => (rupees(pickup.amount), l10n.stagePaid),
      PickupStage.cancelled => (
          l10n.pickupCancelled,
          pickup.cancelReason ?? '',
        ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BalancedText(title, style: text.displaySmall),
          if (line.isNotEmpty) Text(line, style: text.bodyLarge),
          const SizedBox(height: AppSpacing.md),
          Align(
            heightFactor: 0.9,
            child: TruckLoad(
              crates: crates,
              expected: pickup.stage == PickupStage.planned
                  ? cratesFor(pickup.expectedKg)
                  : 0,
              height: isCramped(context) ? 92 : 108,
              label: l10n.cratesOnTruck(crates),
            ),
          ),
        ],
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
            spacing: AppSpacing.lg,
            children: [
              SkeletonBone(height: 64, radius: AppSpacing.radiusLg),
              SkeletonBone(height: 320, radius: AppSpacing.radiusLg),
            ],
          ),
        ),
      );
}
