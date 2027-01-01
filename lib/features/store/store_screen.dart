import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/farmer_app.dart';
import '../../data/models/store.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/store_data.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/bottom_action.dart';
import '../../shared/widgets/choice_row.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/link_row.dart';
import '../../shared/widgets/saved_page.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/stat_tile.dart';
import 'widgets/selling_graphs.dart';
import 'widgets/store_rows.dart';
import 'widgets/to_do_deck.dart';

/// What farmers buy and what they pay. It opens with a pile of cards: for an
/// executive the orders to bring, for the office the money to look for.
class StoreScreen extends ConsumerStatefulWidget {
  const StoreScreen({super.key});

  @override
  ConsumerState<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends ConsumerState<StoreScreen> {
  static const _shown = 8;

  OrderStatus? _only;
  bool _all = false;

  Widget _newOrder() => ShinePrimaryButton(
        label: context.l10n.newOrder,
        icon: Icons.add_rounded,
        onPressed: () => unawaited(context.push(AppRoutes.storeNewOrder())),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isAdmin = ref.watch(userRoleProvider) == UserRole.superAdmin;
    return SavedPage<List<StaffOrder>>(
      title: l10n.storeTitle,
      main: staffOrdersProvider,
      also: [if (isAdmin) staffPaymentsProvider],
      notYet: l10n.storeNotOn,
      hero: (_, orders) => _Hero(orders: orders, isAdmin: isAdmin),
      bottom: (_, __) => BottomAction(child: _newOrder()),
      children: (_, orders) => _content(orders, isAdmin),
    );
  }

  List<Widget> _content(List<StaffOrder> orders, bool isAdmin) {
    final l10n = context.l10n;
    final month = DateTime.now().subtract(const Duration(days: 30));
    final sold = orders.where((order) => !order.cancelled);
    final shown = [
      for (final order in orders)
        if (_only == null || order.bill.status == _only) order,
    ];
    return [
      if (orders.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Text(
            l10n.noStaffOrdersHelp,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        )
      else ...[
        StatGrid(
          children: [
            StatTile(
              icon: Icons.currency_rupee_rounded,
              label: l10n.farmersOwe,
              value: sold.fold(0, (sum, order) => sum + order.bill.due),
              write: (paise) => rupees((paise / 100).round() * 100),
              color: AppColors.chart4,
            ),
            StatTile(
              icon: Icons.trending_up_rounded,
              label: l10n.soldThisMonth,
              value: sold
                  .where((order) => order.bill.placedAt.isAfter(month))
                  .fold(0, (sum, order) => sum + order.bill.total),
              write: (paise) => rupees((paise / 100).round() * 100),
              color: AppColors.chart1,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        ChoiceRow<OrderStatus?>(
          values: [
            null,
            for (final status in OrderStatus.values)
              if (status == _only ||
                  orders.any((order) => order.bill.status == status))
                status,
          ],
          selected: _only,
          label: (status) => switch (status) {
            null => l10n.all,
            OrderStatus.placed => l10n.toDeliver,
            OrderStatus.delivered => l10n.orderDelivered,
            OrderStatus.cancelled => l10n.cancelledLabel,
          },
          onSelected: (status) => setState(() {
            _only = status;
            _all = false;
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        RowGroup(
          children: [
            for (final order in _all ? shown : shown.take(_shown))
              StaffOrderRow(key: ValueKey(order.id), order: order),
          ],
        ),
        if (!_all && shown.length > _shown)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => setState(() => _all = true),
              child: Text(l10n.showAllCount(shown.length)),
            ),
          ),
        if (_only == null) SellingGraphs(orders: orders),
      ],
      const SizedBox(height: AppSpacing.lg),
      RowGroup(
        children: [
          LinkRow(
            icon: Icons.account_balance_wallet_rounded,
            color: AppColors.chart3,
            title: isAdmin ? l10n.paymentsTitle : l10n.recordPayment,
            line: isAdmin ? l10n.paymentsLine : null,
            onTap: () => unawaited(
              context.push(
                isAdmin ? AppRoutes.storePayments : AppRoutes.storePay(),
              ),
            ),
          ),
          LinkRow(
            icon: Icons.sell_rounded,
            color: AppColors.chart2,
            title: l10n.productsAndPrices,
            line: l10n.productsLine,
            onTap: () => unawaited(context.push(AppRoutes.storeProducts)),
          ),
          LinkRow(
            icon: Icons.photo_library_rounded,
            color: AppColors.chart5,
            title: l10n.photosAndVideos,
            line: l10n.mediaLine,
            onTap: () => unawaited(context.push(AppRoutes.storeMedia)),
          ),
        ],
      ),
    ];
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.orders, required this.isAdmin});

  final List<StaffOrder> orders;
  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final toDeliver = [
      for (final order in orders.reversed)
        if (order.toDeliver) order,
    ];
    final toCheck = [
      if (isAdmin)
        for (final payment
            in (ref.watch(staffPaymentsProvider).data ?? const []).reversed)
          if (payment.toCheck) payment,
    ];
    return ToDoHero(
      title: orders.isEmpty
          ? l10n.noOrders
          : toCheck.isNotEmpty
              ? l10n.paymentsToCheck(toCheck.length)
              : l10n.ordersToDeliver(toDeliver.length),
      deck: toCheck.isNotEmpty
          ? PaymentDeck(payments: toCheck)
          : toDeliver.isNotEmpty
              ? OrderDeck(orders: toDeliver)
              : null,
    );
  }
}
