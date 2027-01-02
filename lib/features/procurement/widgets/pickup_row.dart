import 'package:flutter/material.dart';

import '../../../shared/widgets/corners.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/pickup.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/status_chip.dart';
import 'pickup_route.dart';

/// `Today`, `Tomorrow`, `Yesterday`, then `14 Jan`.
String pickupDay(BuildContext context, DateTime day) {
  final away = DateUtils.dateOnly(day)
      .difference(DateUtils.dateOnly(DateTime.now()))
      .inHours;
  return (away / 24).round() == 1
      ? context.l10n.tomorrow
      : dayName(context, day);
}

/// One pickup on one line: the day as a leaf off the calendar, whose crop, and
/// the rupees once they are known.
class PickupRow extends StatelessWidget {
  const PickupRow({
    super.key,
    required this.pickup,
    required this.onTap,
    this.forFarmer = false,
    this.onFarmPage = false,
    this.amongOthers = false,
  });

  final Pickup pickup;
  final VoidCallback onTap;

  /// A farmer knows whose crop it is.
  final bool forFarmer;

  /// The farm is what the page is about; the row says what became of the load.
  final bool onFarmPage;

  /// In a list with other things as well, so it says that it is a pickup.
  final bool amongOthers;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final stacked = isCramped(context);
    final planned = pickup.stage == PickupStage.planned;
    final cancelled = pickup.stage == PickupStage.cancelled;
    final figure = planned || cancelled
        ? ''
        : pickup.amount == 0
            ? l10n.priceToCome
            : rupees(pickup.amount);
    final weight = cancelled || pickup.kg == 0
        ? ''
        : planned
            ? l10n.aboutKg(kilos(pickup.expectedKg))
            : l10n.kgAmount(kilos(pickup.kg));
    final late = planned &&
        DateUtils.dateOnly(pickup.day)
            .isBefore(DateUtils.dateOnly(DateTime.now()));

    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            spacing: AppSpacing.lg,
            children: [
              CalendarLeaf(pickup.day, late: late, faded: cancelled),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      forFarmer || onFarmPage ? pickup.crop : pickup.farmName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    Text(
                      [
                        if (amongOthers) l10n.plusPickup,
                        if (!forFarmer && !onFarmPage) pickup.crop,
                        if (weight.isNotEmpty) weight,
                        if (forFarmer && (planned || cancelled))
                          pickup.farmName
                        else if (forFarmer || onFarmPage)
                          PickupRoute.nameOf(l10n, pickup.stage),
                        if (cancelled && pickup.cancelReason != null)
                          pickup.cancelReason,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium,
                    ),
                    if (stacked && figure.isNotEmpty)
                      Text(figure, style: text.titleSmall),
                    if (pickup.isUnsent || pickup.refused != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: ShineTag(
                          label: pickup.isUnsent
                              ? l10n.notSentYet
                              : l10n.weighingRefusedTag,
                          tone: pickup.isUnsent
                              ? ShineTone.waiting
                              : ShineTone.problem,
                          icon: pickup.isUnsent
                              ? Icons.cloud_upload_rounded
                              : Icons.error_rounded,
                        ),
                      ),
                  ],
                ),
              ),
              if (!stacked && figure.isNotEmpty)
                Text(figure, style: text.titleSmall),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A day torn off a wall calendar.
class CalendarLeaf extends StatelessWidget {
  const CalendarLeaf(
    this.day, {
    super.key,
    this.late = false,
    this.faded = false,
  });

  final DateTime day;

  /// Should have happened already.
  final bool late;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final today = DateUtils.isSameDay(day, DateTime.now());
    final top = late
        ? AppColors.chart4
        : faded
            ? AppColors.textMuted
            : today
                ? AppColors.sun
                : AppColors.chart1;
    return Semantics(
      label: pickupDay(context, day),
      excludeSemantics: true,
      child: MediaQuery.withNoTextScaling(
        child: Container(
          width: 48,
          height: 56,
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(
            color: AppColors.surfaceCard,
            shape: AppTheme.shape(
              Corners.of(context, AppSpacing.radiusSm),
              side: const BorderSide(color: AppColors.hairline),
            ),
          ),
          child: Column(
            children: [
              ColoredBox(
                color: top,
                child: SizedBox(
                  height: 16,
                  width: double.infinity,
                  child: Center(
                    child: FittedBox(
                      child: Text(
                        MaterialLocalizations.of(context)
                            .formatShortMonthDay(day)
                            .replaceAll(RegExp(r'[\d ,.]'), ''),
                        style: text.labelSmall?.copyWith(
                          height: 1.1,
                          color: today && !late ? AppColors.ink : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '${day.day}',
                    style: text.titleLarge?.copyWith(height: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
