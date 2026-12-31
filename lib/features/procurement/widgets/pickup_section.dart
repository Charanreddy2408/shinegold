import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/procurement_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import 'pickup_row.dart';

/// Pickups inside another page: on the home page those still to come, on a
/// farm's page all of its own. Nothing at all while there are none.
class PickupSection extends ConsumerStatefulWidget {
  const PickupSection({
    super.key,
    this.farmId,
    this.openOnly = false,
    this.slipsExcept,
    this.most = 3,
    this.title,
  });

  /// Only this farm's.
  final String? farmId;

  /// Only those with something still to happen.
  final bool openOnly;

  /// Only those that have been weighed, less these, which the page shows in
  /// another way.
  final Set<String?>? slipsExcept;
  final int most;
  final String? title;

  @override
  ConsumerState<PickupSection> createState() => _PickupSectionState();
}

class _PickupSectionState extends ConsumerState<PickupSection> {
  bool _all = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(pickupsProvider.notifier).ensure());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isFarmer = ref.watch(userRoleProvider) == UserRole.farmer;
    final farmId = widget.farmId;
    final pickups = [
      for (final p in ref.watch(pickupsProvider).data ?? const <Pickup>[])
        if ((farmId == null || p.farmId == farmId) &&
            (widget.slipsExcept == null ||
                p.weighing != null && !widget.slipsExcept!.contains(p.id)) &&
            (!widget.openOnly ||
                p.stage == PickupStage.planned ||
                (isFarmer &&
                    p.stage != PickupStage.paid &&
                    p.stage != PickupStage.cancelled)))
          p,
    ];
    // The next day first; what is over stays newest first.
    if (widget.openOnly) pickups.sort((a, b) => a.day.compareTo(b.day));
    if (pickups.isEmpty && farmId == null) return const SizedBox.shrink();
    final shown = _all ? pickups : pickups.take(widget.most).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: widget.title ?? l10n.procurement,
          trailing: farmId != null || isFarmer
              ? null
              : TextButton(
                  onPressed: () =>
                      unawaited(context.push(AppRoutes.procurement)),
                  child: Text(l10n.seeAll),
                ),
        ),
        RowGroup(
          children: [
            for (final pickup in shown)
              PickupRow(
                key: ValueKey(pickup.id),
                pickup: pickup,
                forFarmer: isFarmer,
                onFarmPage: farmId != null,
                onTap: () => unawaited(
                  context.push(
                    isFarmer
                        ? AppRoutes.farmerPickup(pickup.id)
                        : AppRoutes.pickup(pickup.id),
                  ),
                ),
              ),
            // The executive's home page has "See all" above.
            if (shown.length < pickups.length && (isFarmer || farmId != null))
              TextButton(
                onPressed: () => setState(() => _all = true),
                child: Text(l10n.showAllCount(pickups.length)),
              ),
            if (farmId != null && !isFarmer)
              TextButton.icon(
                onPressed: () => unawaited(
                  context.push('${AppRoutes.procurementNew}?farm=$farmId'),
                ),
                icon: const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Icon(Icons.add_rounded),
                ),
                label: Text(l10n.planPickup),
              ),
          ],
        ),
      ],
    );
  }
}
