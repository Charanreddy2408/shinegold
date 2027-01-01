import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/store_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/money_row.dart';
import '../../../shared/widgets/saved_page.dart';
import '../../../shared/widgets/setting_row.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/sum_card.dart';
import 'buyback_sheets.dart';

/// What one farmer sold to Shine Gold and what is still to be paid. Staff write
/// down sales; the office pays and sets the price.
class FarmBuybackScreen extends ConsumerWidget {
  const FarmBuybackScreen({super.key, required this.farmId});

  final String farmId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isAdmin = ref.watch(userRoleProvider) == UserRole.superAdmin;
    final farm = (ref.watch(farmsProvider).data ?? const <Farm>[])
        .where((farm) => farm.id == farmId)
        .firstOrNull;
    return SavedPage<Buyback>(
      title: l10n.soldToShineGold,
      subtitle: farm?.farmer.displayName,
      main: farmBuybackProvider(farmId),
      notYet: l10n.storeNotOn,
      bottom: (context, buyback) => BottomAction(
        child: ShinePrimaryButton(
          label: l10n.addSale,
          icon: Icons.add_rounded,
          onPressed: buyback.rate <= 0
              ? null
              : () => unawaited(
                    showAddSale(
                      context,
                      farmId: farmId,
                      crop: farm?.crop ?? '',
                      rate: buyback.rate,
                    ),
                  ),
        ),
      ),
      children: (context, buyback) => _content(context, buyback, isAdmin),
    );
  }

  List<Widget> _content(BuildContext context, Buyback buyback, bool isAdmin) {
    final l10n = context.l10n;
    final unpaid = [
      for (final sale in buyback.sales)
        if (!sale.paid) sale,
    ];
    return [
      const SizedBox(height: AppSpacing.sm),
      if (buyback.sales.isEmpty && buyback.earned == 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: Text(
            buyback.rate > 0
                ? l10n.noStaffSalesHelp
                : isAdmin
                    ? l10n.priceForKgHelp
                    : l10n.noPriceYet,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        )
      else
        SumCard(
          lines: [
            (l10n.soldSoFar, l10n.kgAmount(kilos(buyback.soldKg))),
            (l10n.farmerEarned, rupees(buyback.earned)),
            (l10n.farmerWasPaid, '− ${rupees(buyback.paid)}'),
          ],
          result: (l10n.stillToPay, rupees(buyback.toCome)),
        ),
      if (isAdmin && unpaid.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            0,
          ),
          child: ShineSecondaryButton(
            icon: Icons.currency_rupee_rounded,
            label: l10n.payFarmer,
            onPressed: () => unawaited(
              showPayOut(context, farmId: farmId, sales: unpaid),
            ),
          ),
        ),
      const SizedBox(height: AppSpacing.lg),
      RowGroup(
        children: [
          SettingRow(
            icon: Icons.sell_rounded,
            color: AppColors.chart2,
            title: l10n.priceForKg,
            value: buyback.rate > 0 ? rupees(buyback.rate) : '–',
            onTap: isAdmin
                ? () => unawaited(
                      showBuybackRate(
                        context,
                        farmId: farmId,
                        rate: buyback.rate,
                      ),
                    )
                : null,
          ),
        ],
      ),
      if (buyback.sales.isNotEmpty) ...[
        SectionHeader(title: l10n.soldByFarmer),
        RowGroup(
          children: [
            for (final sale in buyback.sales)
              MoneyRow(
                key: ValueKey(sale.id),
                color: AppColors.chart4,
                icon: Icons.agriculture_rounded,
                title: sale.crop.isEmpty
                    ? shortDay(context, sale.soldOn)
                    : sale.crop,
                line: '${shortDay(context, sale.soldOn)} · '
                    '${l10n.kgAt(kilos(sale.kg), rupees(sale.rate))}',
                amount: rupees(sale.amount),
                tag: sale.paid
                    ? null
                    : ShineTag(
                        label: l10n.stillToPay,
                        tone: ShineTone.waiting,
                        icon: Icons.schedule_rounded,
                      ),
              ),
          ],
        ),
      ],
      if (buyback.payouts.isNotEmpty) ...[
        SectionHeader(title: l10n.paidToFarmer),
        RowGroup(
          children: [
            for (final payout in buyback.payouts)
              MoneyRow(
                icon: Icons.north_east_rounded,
                color: AppColors.chart3,
                title: shortDay(context, payout.paidAt),
                line: payout.reference == null
                    ? l10n.farmerWasPaid
                    : l10n.referenceNumber(payout.reference!),
                amount: rupees(payout.amount),
              ),
          ],
        ),
      ],
    ];
  }
}
