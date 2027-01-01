import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/store.dart';
import '../../../shared/motion/card_deck.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/balanced_text.dart';
import '../../../shared/widgets/farm_mark.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/stat_tile.dart';
import 'store_rows.dart';

/// How much there is to do in words, and the pile under it.
class ToDoHero extends StatelessWidget {
  const ToDoHero({super.key, required this.title, this.deck});

  final String title;
  final Widget? deck;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Semantics(
                header: true,
                child: BalancedText(
                  title,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ),
            if (deck != null) deck!,
          ],
        ),
      );
}

/// Orders that still have to go out, the one that waits longest on top.
class OrderDeck extends StatelessWidget {
  const OrderDeck({super.key, required this.orders});

  final List<StaffOrder> orders;

  @override
  Widget build(BuildContext context) => CardDeck<StaffOrder>(
        items: orders,
        idOf: (order) => order.id,
        builder: (context, order) => _ToDoCard(
          mark: FarmMark(
            farmId: order.farmId,
            name: order.farmName,
            size: 52,
            hero: false,
          ),
          who: order.farmerName,
          what: itemsLine(order.bill),
          amount: rupees(order.bill.total),
          day: dayName(context, order.bill.placedAt),
          onTap: () => unawaited(context.push(AppRoutes.storeOrder(order.id))),
        ),
      );
}

/// Money that somebody has to look for in the bank, the oldest on top.
class PaymentDeck extends StatelessWidget {
  const PaymentDeck({super.key, required this.payments});

  final List<StaffPayment> payments;

  @override
  Widget build(BuildContext context) => CardDeck<StaffPayment>(
        items: payments,
        idOf: (payment) => payment.id,
        builder: (context, payment) {
          final (icon, color, name) =
              paymentLook(context.l10n, payment.payment.method);
          final reference = payment.payment.reference;
          return _ToDoCard(
            mark: TintIcon(icon: icon, color: color, size: 52),
            who: payment.farmerName,
            what: reference == null ? name : '$name · $reference',
            amount: rupees(payment.payment.amount),
            day: dayName(context, payment.payment.at),
            onTap: () =>
                unawaited(context.push(AppRoutes.storePayment(payment.id))),
          );
        },
      );
}

class _ToDoCard extends StatelessWidget {
  const _ToDoCard({
    required this.mark,
    required this.who,
    required this.what,
    required this.amount,
    required this.day,
    required this.onTap,
  });

  final Widget mark;
  final String who;
  final String what;
  final String amount;
  final String day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ShineCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            spacing: AppSpacing.md,
            children: [
              mark,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      who,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    Text(
                      what,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Row(
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(amount, style: text.headlineMedium),
                ),
              ),
              Text(day, style: text.bodyMedium),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 20,
                color: AppColors.leaf,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
