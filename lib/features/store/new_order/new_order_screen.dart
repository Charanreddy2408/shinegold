import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/action_key.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../data/models/farmer_app.dart';
import '../../../data/models/store.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/store_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/utils/number_input.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_picker.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/saved_page.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/step_form.dart';
import '../../../shared/widgets/sum_card.dart';
import '../../../shared/widgets/ux_components.dart';
import '../widgets/owes_line.dart';
import 'order_bar.dart';
import 'product_line.dart';

/// Which farmer, what they need, and the bill that adds itself up.
class NewOrderScreen extends ConsumerStatefulWidget {
  const NewOrderScreen({super.key, this.farmId});

  /// Already chosen when coming from the farm's own page.
  final String? farmId;

  @override
  ConsumerState<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends ConsumerState<NewOrderScreen> {
  late String? _farmId = widget.farmId;
  final _discount = TextEditingController();
  final _counts = <String, int>{};
  final _actionKey = newActionKey();
  bool _usePoints = false;
  bool _checked = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(staffProductsProvider.notifier).ensure());
      unawaited(ref.read(farmsProvider.notifier).ensure());
      _lookUpFarmer();
    });
  }

  @override
  void dispose() {
    _discount.dispose();
    super.dispose();
  }

  void _lookUpFarmer() {
    final farmId = _farmId;
    if (farmId != null) {
      unawaited(ref.read(standingProvider(farmId).notifier).ensure());
    }
  }

  OrderDraft _draft(List<Product> products, FarmerStanding? standing) {
    final counts = {
      for (final product in products)
        if ((_counts[product.id] ?? 0) > 0) product: _counts[product.id]!,
    };
    final plain = OrderDraft(
      counts: counts,
      discount: paiseFrom(_discount.text) ?? 0,
    );
    if (!_usePoints || standing == null || standing.points <= 0) return plain;
    // Never more points than the order costs.
    final each = standing.pointsValue / standing.points;
    final most = each <= 0 ? 0 : (plain.total / each).floor();
    final points = most.clamp(0, standing.points);
    return OrderDraft(
      counts: counts,
      discount: plain.discount,
      points: points,
      pointsValue: (points * each).round(),
    );
  }

  Future<void> _save(OrderDraft draft) async {
    if (_busy) return;
    setState(() => _checked = true);
    if (_farmId == null || draft.isEmpty || draft.total < 0) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final order =
          await ref.read(storeProvider).placeOrder(_farmId!, draft, _actionKey);
      if (mounted) {
        context.pushReplacement(AppRoutes.storeOrder(order.id, isNew: true));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = formatApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final products = ref.watch(staffProductsProvider);
    final farmId = _farmId;
    final standing =
        farmId == null ? null : ref.watch(standingProvider(farmId)).data;
    final farm = (ref.watch(farmsProvider).data ?? const <Farm>[])
        .where((farm) => farm.id == farmId)
        .firstOrNull;
    final draft = _draft(products.data ?? const [], standing);
    final tooBig = draft.total < 0;
    final missing = [farmId == null, draft.isEmpty, tooBig]
        .where((isMissing) => isMissing)
        .length;
    return Scaffold(
      body: AppBackground(
        header: PageHeader(title: l10n.newOrder, leading: const BackButton()),
        child: IgnorePointer(
          ignoring: _busy,
          child: StepPage(
            children: [
              SectionHeader(title: l10n.whichFarm, atTop: true),
              FarmPicker(
                farmId: farmId,
                onChosen: (id) {
                  setState(() {
                    _farmId = id;
                    _usePoints = false;
                  });
                  _lookUpFarmer();
                },
                fixed: widget.farmId != null,
                missing: _checked,
              ),
              if (farm != null && standing != null && standing.toPay > 0)
                OwesLine(name: farm.farmer.displayName, paise: standing.toPay),
              SectionHeader(title: l10n.whatTheyNeed),
              ..._products(products.data, products.error),
              if (!draft.isEmpty) ..._bill(draft, standing, tooBig: tooBig),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: FriendlyErrorBanner(
                    message: _error!,
                    icon: Icons.error_outline_rounded,
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: StepAction(
        label: l10n.placeOrder,
        busy: _busy,
        missing: _checked ? missing : 0,
        above: OrderBar(draft: draft),
        onPressed: () => unawaited(_save(draft)),
      ),
    );
  }

  List<Widget> _products(List<Product>? products, Object? error) {
    final l10n = context.l10n;
    if (products == null) {
      return [
        if (error == null)
          const ShineShimmer(child: RowsSkeleton())
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: FriendlyErrorBanner(
              message: formatApiError(error),
              onRetry: () => unawaited(
                ref.read(staffProductsProvider.notifier).refresh(),
              ),
            ),
          ),
      ];
    }
    if (products.isEmpty) {
      return [_sides(Text(l10n.officeAddsProducts))];
    }
    return [
      RowGroup(
        indent: 104,
        children: [
          // What can be ordered first.
          for (final inStock in [true, false])
            for (final product in products)
              if (product.available == inStock)
                ProductLine(
                  key: ValueKey(product.id),
                  product: product,
                  count: _counts[product.id] ?? 0,
                  onChanged: (count) =>
                      setState(() => _counts[product.id] = count),
                ),
        ],
      ),
      if (_checked && _counts.values.every((count) => count == 0))
        _sides(
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              l10n.addProductsFirst,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: AppColors.error),
            ),
          ),
        ),
    ];
  }

  List<Widget> _bill(
    OrderDraft draft,
    FarmerStanding? standing, {
    required bool tooBig,
  }) {
    final l10n = context.l10n;
    final points = standing?.points ?? 0;
    return [
      SectionHeader(title: l10n.billLabel),
      _sides(
        TextField(
          controller: _discount,
          keyboardType: numberPad,
          inputFormatters: [amountLetters],
          decoration: InputDecoration(
            labelText: l10n.discountInput,
            prefixText: '₹ ',
            errorText: tooBig ? l10n.discountTooBig : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      if (points > 0) ...[
        RowGroup(
          children: [
            SwitchListTile(
              value: _usePoints,
              onChanged: (use) => setState(() => _usePoints = use),
              title: Text(l10n.usePoints(points)),
              subtitle: Text(l10n.amountOff(rupees(standing!.pointsValue))),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
      SumCard(
        lines: [
          (l10n.priceOfItems, rupees(draft.subtotal)),
          if (draft.discount > 0)
            (l10n.discountLabel, '− ${rupees(draft.discount)}'),
          if (draft.points > 0)
            (l10n.pointsUsed(draft.points), '− ${rupees(draft.pointsValue)}'),
        ],
        result: (l10n.total, rupees(tooBig ? 0 : draft.total)),
      ),
    ];
  }

  Widget _sides(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: child,
      );
}
