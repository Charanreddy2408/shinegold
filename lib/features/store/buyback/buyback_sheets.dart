import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/action_key.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/motion/rolling_number.dart';
import '../../../shared/providers/store_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/utils/number_input.dart';
import '../../../shared/widgets/send_sheet.dart';

Future<void> showBuybackRate(
  BuildContext context, {
  required String farmId,
  required int rate,
}) {
  final l10n = context.l10n;
  return openSendSheet(
    context,
    AskSheet(
      title: l10n.priceForKg,
      help: l10n.priceForKgHelp,
      label: l10n.priceInput,
      start: rate > 0 ? rupees(rate).replaceAll(RegExp('[₹,]'), '') : '',
      letters: amountLetters,
      button: l10n.save,
      check: (text) => (paiseFrom(text) ?? 0) <= 0 ? l10n.enterAmount : null,
      send: (ref, text) => ref
          .read(storeProvider)
          .setBuybackRate(paiseFrom(text)!, farmId: farmId),
    ),
    done: l10n.savedName(l10n.priceForKg),
  );
}

Future<void> showAddSale(
  BuildContext context, {
  required String farmId,
  required String crop,
  required int rate,
}) =>
    openSendSheet(
      context,
      _SaleSheet(farmId: farmId, crop: crop, rate: rate),
      done: context.l10n.saleSaved,
    );

Future<void> showPayOut(
  BuildContext context, {
  required String farmId,
  required List<BuybackSale> sales,
}) =>
    openSendSheet(
      context,
      _PayOutSheet(farmId: farmId, sales: sales),
      done: context.l10n.paidToFarmer,
    );

class _SaleSheet extends ConsumerStatefulWidget {
  const _SaleSheet({
    required this.farmId,
    required this.crop,
    required this.rate,
  });

  final String farmId;
  final String crop;
  final int rate;

  @override
  ConsumerState<_SaleSheet> createState() => _SaleSheetState();
}

class _SaleSheetState extends ConsumerState<_SaleSheet> {
  late final _crop = TextEditingController(text: widget.crop);
  final _kg = TextEditingController();
  final _actionKey = newActionKey();
  DateTime _day = DateUtils.dateOnly(DateTime.now());

  @override
  void dispose() {
    _crop.dispose();
    _kg.dispose();
    super.dispose();
  }

  double get _weight => weightFrom(_kg.text) ?? 0;

  Future<void> _chooseDay() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateUtils.addDaysToDate(today, -365),
      lastDate: today,
    );
    if (day != null && mounted) setState(() => _day = day);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return SendSheet(
      title: l10n.addSale,
      button: l10n.save,
      problem: () => _crop.text.trim().isEmpty
          ? l10n.cropInput
          : _weight <= 0
              ? l10n.enterWeight
              : null,
      send: () => ref.read(storeProvider).recordSale(
            widget.farmId,
            day: _day,
            crop: _crop.text.trim(),
            kg: _weight,
            actionKey: _actionKey,
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          TextField(
            controller: _crop,
            textCapitalization: TextCapitalization.words,
            maxLength: 80,
            decoration:
                InputDecoration(labelText: l10n.cropInput, counterText: ''),
          ),
          TextField(
            controller: _kg,
            autofocus: widget.crop.isNotEmpty,
            keyboardType: numberPad,
            inputFormatters: [weightLetters],
            style: text.titleLarge,
            decoration: InputDecoration(labelText: l10n.weightKg),
            onChanged: (_) => setState(() {}),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded),
            title: Text(dayName(context, _day)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => unawaited(_chooseDay()),
          ),
          _Total(
            line: l10n.kgAt(kilos(_weight), rupees(widget.rate)),
            paise: (_weight * widget.rate).round(),
          ),
        ],
      ),
    );
  }
}

class _PayOutSheet extends ConsumerStatefulWidget {
  const _PayOutSheet({required this.farmId, required this.sales});

  final String farmId;
  final List<BuybackSale> sales;

  @override
  ConsumerState<_PayOutSheet> createState() => _PayOutSheetState();
}

class _PayOutSheetState extends ConsumerState<_PayOutSheet> {
  late final _chosen = {for (final sale in widget.sales) sale.id};
  final _reference = TextEditingController();
  final _actionKey = newActionKey();

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sales = [
      for (final sale in widget.sales)
        if (_chosen.contains(sale.id)) sale,
    ];
    return SendSheet(
      title: l10n.payFarmer,
      help: l10n.chooseSales,
      button: l10n.markPaid,
      slide: true,
      problem: () => sales.isEmpty
          ? l10n.chooseSales
          : _reference.text.trim().length < 4
              ? l10n.enterReference
              : null,
      send: () => ref.read(storeProvider).payOut(
            widget.farmId,
            sales: sales,
            reference: _reference.text.trim(),
            actionKey: _actionKey,
          ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          Column(
            children: [
              for (final sale in widget.sales)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _chosen.contains(sale.id),
                  onChanged: (chosen) => setState(
                    () => chosen == true
                        ? _chosen.add(sale.id)
                        : _chosen.remove(sale.id),
                  ),
                  title: Text(rupees(sale.amount)),
                  subtitle: Text(
                    '${shortDay(context, sale.soldOn)} · '
                    '${l10n.kgAmount(kilos(sale.kg))}',
                  ),
                ),
            ],
          ),
          _Total(
            line: l10n.total,
            paise: sales.fold(0, (sum, sale) => sum + sale.amount),
          ),
          TextField(
            controller: _reference,
            maxLength: 60,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: l10n.bankReference,
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }
}

/// What it comes to, rolling on while somebody types or ticks.
class _Total extends StatelessWidget {
  const _Total({required this.line, required this.paise});

  final String line;
  final int paise;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      spacing: AppSpacing.lg,
      children: [
        Expanded(child: Text(line, style: text.bodyLarge)),
        RollingNumber(rupees(paise), style: text.headlineSmall),
      ],
    );
  }
}
