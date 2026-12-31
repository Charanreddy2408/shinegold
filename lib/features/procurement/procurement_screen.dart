import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_exception.dart';
import '../../core/network/trouble.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/pickup.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/procurement_data.dart';
import '../../shared/utils/cramped.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/bottom_action.dart';
import '../../shared/widgets/choice_row.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/link_row.dart';
import '../../shared/widgets/saved_notice.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/sky_field.dart';
import '../../shared/widgets/stat_tile.dart';
import '../../shared/widgets/weather_art.dart';
import 'widgets/buying_graphs.dart';
import 'widgets/pickup_row.dart';
import 'widgets/pickup_words.dart';
import 'widgets/truck_load.dart';

/// Every load Shine Gold buys, from the plan to the money. An executive sees
/// what to weigh next; the office sees whom to pay.
class ProcurementScreen extends ConsumerStatefulWidget {
  const ProcurementScreen({super.key});

  @override
  ConsumerState<ProcurementScreen> createState() => _ProcurementScreenState();
}

class _ProcurementScreenState extends ConsumerState<ProcurementScreen> {
  PickupStage? _only;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(pickupsProvider.notifier).ensure());
      unawaited(ref.read(cropRatesProvider.notifier).ensure());
      unawaited(ref.read(procurementProvider).sendWaiting());
    });
  }

  Future<void> _refresh() => Future.wait([
        ref.read(pickupsProvider.notifier).refresh(),
        ref.read(cropRatesProvider.notifier).refresh(),
      ]);

  void _plan() => unawaited(context.push(AppRoutes.procurementNew));

  void _open(Pickup pickup) =>
      unawaited(context.push(AppRoutes.pickup(pickup.id)));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(pickupsProvider);
    final isAdmin = ref.watch(userRoleProvider) == UserRole.superAdmin;
    final all = saved.data;
    final header = PageHeader(
      title: l10n.procurement,
      leading: const BackButton(),
    );

    if (all == null && !saved.isFirstLoad) {
      final trouble = Trouble.of(saved.error);
      // A server from before procurement does not know the address.
      final notYet = trouble == Trouble.gone || trouble == Trouble.notReady;
      return Scaffold(
        body: AppBackground(
          header: header,
          child: notYet
              ? ShineEmptyState(
                  icon: Icons.local_shipping_rounded,
                  weather: Weather.digging,
                  title: l10n.procurementNotOn,
                  subtitle: l10n.procurementNotOnHelp,
                  action: ShineSecondaryButton(
                    label: l10n.refreshStatus,
                    icon: Icons.refresh_rounded,
                    onPressed: _refresh,
                  ),
                )
              : ShineEmptyState.error(
                  context: context,
                  message: formatApiError(saved.error!),
                  error: saved.error,
                  onRetry: _refresh,
                ),
        ),
      );
    }
    if (all != null && all.isEmpty) {
      return Scaffold(
        body: AppBackground(
          header: header,
          child: ShineEmptyState(
            icon: Icons.local_shipping_rounded,
            title: l10n.noPickups,
            subtitle: l10n.noPickupsHelp,
            action: ShinePrimaryButton(
              label: l10n.planPickup,
              icon: Icons.add_rounded,
              onPressed: _plan,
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
        hero: all == null
            ? const HeroSkeleton()
            : _Hero(pickups: all, isAdmin: isAdmin),
        sheet: all == null
            ? const [_Skeleton()]
            : [
                SavedNotice(saved: saved, onRetry: _refresh),
                ..._content(all, isAdmin),
              ],
      ),
      bottomNavigationBar: BottomAction(
        child: ShinePrimaryButton(
          label: l10n.planPickup,
          icon: Icons.add_rounded,
          onPressed: _plan,
        ),
      ),
    );
  }

  List<Widget> _content(List<Pickup> all, bool isAdmin) {
    final l10n = context.l10n;
    List<Pickup> at(PickupStage stage) => [
          for (final p in all)
            if (p.stage == stage) p
        ];
    // What waits longest comes first; what is done, the newest.
    final groups = [
      (
        PickupStage.planned,
        at(PickupStage.planned)..sort((a, b) => a.day.compareTo(b.day)),
      ),
      (PickupStage.weighed, at(PickupStage.weighed).reversed.toList()),
      (PickupStage.received, at(PickupStage.received).reversed.toList()),
      (PickupStage.paid, at(PickupStage.paid)),
      (PickupStage.cancelled, at(PickupStage.cancelled)),
    ];
    final since = DateTime.now().subtract(const Duration(days: 30));
    final month = all.where(
      (p) =>
          p.weighing != null &&
          p.stage != PickupStage.cancelled &&
          p.weighing!.at.isAfter(since),
    );
    final shown = [
      for (final group in groups)
        if ((_only == null || _only == group.$1) && group.$2.isNotEmpty) group,
    ];

    return [
      StatGrid(
        children: [
          StatTile(
            icon: Icons.currency_rupee_rounded,
            label: l10n.moneyToPay,
            value: all
                .where((p) => p.isOwed)
                .fold<double>(0, (sum, p) => sum + p.amount),
            write: (paise) => rupees((paise / 100).round() * 100),
            color: AppColors.chart4,
          ),
          StatTile(
            icon: Icons.scale_rounded,
            label: l10n.boughtThisMonth,
            value: month.fold(0, (kg, p) => kg + p.kg),
            write: (kg) => l10n.kgAmount(kilos(kg.roundToDouble())),
            color: AppColors.chart1,
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      ChoiceRow<PickupStage?>(
        values: [
          null,
          for (final (stage, pickups) in groups)
            if (pickups.isNotEmpty || stage == _only) stage,
        ],
        selected: _only,
        label: (stage) => stage == null
            ? l10n.all
            : '${stageToDo(l10n, stage)} '
                '${groups.firstWhere((g) => g.$1 == stage).$2.length}',
        onSelected: (stage) => setState(() => _only = stage),
      ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(l10n.noPickupsHere, textAlign: TextAlign.center),
        ),
      for (final (stage, pickups) in shown) ...[
        SectionHeader(title: stageToDo(l10n, stage)),
        RowGroup(
          indent: 76,
          children: [
            for (final pickup in pickups)
              PickupRow(
                key: ValueKey(pickup.id),
                pickup: pickup,
                onTap: () => _open(pickup),
              ),
          ],
        ),
      ],
      if (_only == null) ...[
        const SizedBox(height: AppSpacing.sm),
        BuyingGraphs(pickups: all),
      ],
      const SizedBox(height: AppSpacing.lg),
      RowGroup(
        children: [
          LinkRow(
            icon: Icons.sell_rounded,
            color: AppColors.chart2,
            title: l10n.ratesTitle,
            line: l10n.ratesLine,
            onTap: () => unawaited(context.push(AppRoutes.procurementRates)),
          ),
        ],
      ),
    ];
  }
}

/// The next thing to do in words, and the truck that has to be filled today.
class _Hero extends StatelessWidget {
  const _Hero({required this.pickups, required this.isAdmin});

  final List<Pickup> pickups;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final toWeigh = [
      for (final p in pickups)
        if (p.stage == PickupStage.planned) p,
    ]..sort((a, b) => a.day.compareTo(b.day));
    final owed = pickups.where((p) => p.isOwed).length;
    final next = toWeigh.firstOrNull;
    // What is on the road now, else the crates the next pickup needs.
    final onTheRoad = [
      for (final p in pickups)
        if (p.stage == PickupStage.weighed) ...p.weighing?.crates ?? const [],
    ].length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xs,
        AppSpacing.xl,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: BalancedText(
              isAdmin
                  ? l10n.pickupsToPay(owed)
                  : l10n.pickupsToWeigh(toWeigh.length),
              style: text.headlineMedium,
            ),
          ),
          if (next != null)
            Text(
              '${pickupDay(context, next.day)}: ${next.farmName}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.bodyLarge,
            ),
          const SizedBox(height: AppSpacing.md),
          // The truck stands on the hills below.
          Align(
            alignment: Alignment.bottomCenter,
            heightFactor: 0.9,
            child: TruckLoad(
              crates: onTheRoad,
              expected: onTheRoad > 0 ? 0 : cratesFor(next?.expectedKg ?? 0),
              height: isCramped(context) ? 96 : 116,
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
        child: Column(
          spacing: AppSpacing.lg,
          children: [
            StatGrid(
              children: [
                SkeletonBone(height: 152, radius: AppSpacing.radiusLg),
                SkeletonBone(height: 152, radius: AppSpacing.radiusLg),
              ],
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: SkeletonBone(height: 232, radius: AppSpacing.radiusLg),
            ),
          ],
        ),
      );
}
