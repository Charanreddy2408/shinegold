import 'package:flutter/material.dart';

import '../../data/models/farmer_app.dart';
import '../utils/l10n_ext.dart';
import 'status_chip.dart';

/// Where an order is, in a word.
class OrderStatusTag extends StatelessWidget {
  const OrderStatusTag(this.status, {super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return switch (status) {
      OrderStatus.placed => ShineTag(
          label: l10n.orderPlaced,
          tone: ShineTone.waiting,
          icon: Icons.schedule_rounded,
        ),
      OrderStatus.delivered => ShineTag(
          label: l10n.orderDelivered,
          tone: ShineTone.done,
          icon: Icons.check_circle_rounded,
        ),
      OrderStatus.cancelled => ShineTag(
          label: l10n.cancelledLabel,
          icon: Icons.cancel_rounded,
        ),
    };
  }
}
