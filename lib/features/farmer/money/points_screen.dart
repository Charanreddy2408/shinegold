import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/farm_row.dart';
import '../widgets/farmer_page.dart';
import '../widgets/money_row.dart';

/// Points from bringing other farmers in, and what they are worth.
class PointsScreen extends StatelessWidget {
  const PointsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return FarmerPage<PointsWallet>(
      title: l10n.pointsLabel,
      main: pointsProvider,
      children: (context, wallet) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.pointsCount(wallet.balance),
                style: text.displaySmall,
              ),
              if (wallet.value > 0)
                Text(
                  l10n.pointsOffNextOrder(rupees(wallet.value)),
                  style: text.bodyLarge,
                ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.referralHelp, style: text.bodyLarge),
            ],
          ),
        ),
        if (wallet.entries.isNotEmpty)
          RowGroup(
            children: [
              for (final entry in wallet.entries)
                MoneyRow(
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
