import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/day_ring.dart';
import '../../../shared/widgets/shine_buttons.dart';

/// What the farmer owes, the largest thing on the page. The sun's rays fill
/// with the share of the bills that is paid: a full sun means all paid.
class BalanceCard extends StatelessWidget {
  const BalanceCard({super.key, required this.balance, this.onPay});

  static const _rays = 12;

  final FarmerBalance balance;
  final VoidCallback? onPay;

  /// Never full before the last rupee, and never empty after the first.
  static int raysFor(FarmerBalance balance) {
    if (balance.billed <= 0) return 0;
    if (balance.paid >= balance.billed) return _rays;
    if (balance.paid <= 0) return 0;
    return (balance.paid * _rays ~/ balance.billed).clamp(1, _rays - 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final owes = balance.toPay > 0;
    final allPaid = balance.billed > 0 && balance.paid >= balance.billed;
    return SunCard(
      title: owes
          ? l10n.youNeedToPay
          : allPaid
              ? l10n.allPaid
              : l10n.nothingToPay,
      amount: owes ? rupees(balance.toPay) : null,
      lines: [
        if (balance.checking > 0)
          l10n.moneyBeingChecked(rupees(balance.checking)),
      ],
      rays: raysFor(balance),
      totalRays: balance.billed > 0 ? _rays : 0,
      ringLabel: l10n.paidOutOf(rupees(balance.paid), rupees(balance.billed)),
      icon: allPaid ? Icons.check_rounded : Icons.currency_rupee_rounded,
      button: owes && onPay != null
          ? ShinePrimaryButton(
              onLeaf: true,
              label: l10n.payNow,
              onPressed: onPay,
            )
          : null,
    );
  }
}

/// The leaf card with the logo's sun beside one large amount.
class SunCard extends StatelessWidget {
  const SunCard({
    super.key,
    required this.title,
    this.amount,
    this.lines = const [],
    required this.rays,
    required this.totalRays,
    required this.ringLabel,
    required this.icon,
    this.button,
  });

  final String title;
  final String? amount;
  final List<String> lines;
  final int rays;
  final int totalRays;

  /// The sun in words, for a screen reader.
  final String ringLabel;
  final IconData icon;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ring = isCramped(context) ? 72.0 : 96.0;
    TextStyle? white(TextStyle? style) => style?.copyWith(color: Colors.white);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: AppColors.leaf,
          shape: AppTheme.shape(AppSpacing.radiusXl),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: AppSpacing.lg,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: white(
                              amount == null
                                  ? text.headlineSmall
                                  : text.bodyLarge,
                            ),
                          ),
                        ),
                        if (amount != null)
                          // An amount is never cut or broken over two lines.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              amount!,
                              style: white(text.displaySmall),
                            ),
                          ),
                        for (final line in lines)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.xs),
                            child: Text(line, style: white(text.bodyMedium)),
                          ),
                      ],
                    ),
                  ),
                  DayRing(
                    done: rays,
                    total: totalRays,
                    size: ring,
                    semanticLabel: ringLabel,
                    child: Icon(icon, color: Colors.white, size: ring * 0.36),
                  ),
                ],
              ),
              if (button != null) ...[
                const SizedBox(height: AppSpacing.xl),
                button!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
