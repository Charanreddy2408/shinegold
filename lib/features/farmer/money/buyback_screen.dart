import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../procurement/widgets/pickup_section.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/saved_page.dart';
import '../../../shared/widgets/money_row.dart';
import '../../../shared/widgets/sum_card.dart';
import '../../../core/theme/app_colors.dart';

/// What Shine Gold bought back: sold, earned, paid, and still to come.
class BuybackScreen extends StatelessWidget {
  const BuybackScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SavedPage<Buyback>(
      title: l10n.soldToShineGold,
      main: buybackProvider,
      empty: (_, buyback) => buyback.sales.isEmpty && buyback.earned == 0
          ? ShineEmptyState(
              icon: Icons.agriculture_rounded,
              title: l10n.noSales,
              subtitle: l10n.noSalesHelp,
            )
          : null,
      children: (context, buyback) => [
        const SizedBox(height: AppSpacing.sm),
        SumCard(
          above: buyback.rate > 0 ? l10n.rateToday(rupees(buyback.rate)) : null,
          lines: [
            (l10n.soldSoFar, l10n.kgAmount(kilos(buyback.soldKg))),
            (l10n.youEarned, rupees(buyback.earned)),
            (l10n.paidToYou, '− ${rupees(buyback.paid)}'),
          ],
          result: (l10n.stillToCome, rupees(buyback.toCome)),
        ),
        // Weighed, but not in the accounts yet.
        PickupSection(
          slipsExcept: {for (final sale in buyback.sales) sale.pickupId},
          title: l10n.weighingSlips,
        ),
        if (buyback.sales.isNotEmpty) ...[
          SectionHeader(title: l10n.whatYouSold),
          RowGroup(
            children: [
              for (final sale in buyback.sales)
                MoneyRow(
                  color: AppColors.chart4,
                  icon: Icons.agriculture_rounded,
                  title: shortDay(context, sale.soldOn),
                  line: l10n.kgAt(kilos(sale.kg), rupees(sale.rate)),
                  amount: rupees(sale.amount),
                  onTap: sale.pickupId == null
                      ? null
                      : () => unawaited(
                            context
                                .push(AppRoutes.farmerPickup(sale.pickupId!)),
                          ),
                  tag: sale.paid
                      ? null
                      : ShineTag(
                          label: l10n.stillToCome,
                          tone: ShineTone.waiting,
                          icon: Icons.schedule_rounded,
                        ),
                ),
            ],
          ),
        ],
        if (buyback.payouts.isNotEmpty) ...[
          SectionHeader(title: l10n.shineGoldPaidYou),
          RowGroup(
            children: [
              for (final payout in buyback.payouts)
                MoneyRow(
                  icon: Icons.south_west_rounded,
                  title: shortDay(context, payout.paidAt),
                  line: payout.reference == null
                      ? l10n.paidToYou
                      : l10n.referenceNumber(payout.reference!),
                  amount: rupees(payout.amount),
                  isIn: true,
                ),
            ],
          ),
        ],
      ],
    );
  }
}
