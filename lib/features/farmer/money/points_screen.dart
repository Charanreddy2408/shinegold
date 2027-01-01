import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/farm_row.dart';
import '../widgets/balance_card.dart';
import '../../../shared/widgets/saved_page.dart';
import '../../../shared/widgets/money_row.dart';
import '../../../core/theme/app_colors.dart';

/// Points from bringing other farmers in, and what they are worth.
class PointsScreen extends StatelessWidget {
  const PointsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return SavedPage<PointsWallet>(
      title: l10n.pointsLabel,
      main: pointsProvider,
      hero: (context, wallet) => SunCard(
        amount: '${wallet.balance}',
        lines: [
          if (wallet.value > 0) l10n.pointsOffNextOrder(rupees(wallet.value)),
        ],
        rays: wallet.balance > 0 ? 12 : 0,
        totalRays: 12,
        ringLabel: l10n.pointsCount(wallet.balance),
        icon: Icons.stars_rounded,
      ),
      children: (context, wallet) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Text(l10n.referralHelp, style: text.bodyLarge),
        ),
        if (wallet.entries.isNotEmpty)
          RowGroup(
            children: [
              for (final entry in wallet.entries)
                MoneyRow(
                  color: entry.reason == PointReason.referral
                      ? AppColors.chart5
                      : AppColors.chart3,
                  icon: switch (entry.reason) {
                    PointReason.referral => Icons.person_add_rounded,
                    PointReason.usedOnOrder => Icons.receipt_long_rounded,
                    PointReason.adjusted => Icons.tune_rounded,
                  },
                  title: switch (entry.reason) {
                    PointReason.referral => entry.detail == null
                        ? l10n.aFarmerJoined
                        : l10n.farmerJoined(entry.detail!),
                    PointReason.usedOnOrder => l10n.usedOnOrder,
                    PointReason.adjusted => l10n.changedByOffice,
                  },
                  line: shortDay(context, entry.at),
                  amount: entry.points > 0
                      ? '+ ${entry.points}'
                      : '− ${-entry.points}',
                  isIn: entry.points > 0,
                ),
            ],
          ),
      ],
    );
  }
}
