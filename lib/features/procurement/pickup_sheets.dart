import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/action_key.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/pickup.dart';
import '../../shared/providers/procurement_data.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/choice_grid.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_sheet.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/ux_components.dart';

/// The load is at the store: weighed again, so what was lost on the road shows.
Future<void> showArrivedAtStore(BuildContext context, Pickup pickup) {
  final l10n = context.l10n;
  return _ask(
    context,
    _Question(
      title: l10n.arrivedAtStore,
      help: l10n.storeHelp(kilos(pickup.kg)),
      label: l10n.weightAtStore,
      start: kilos(pickup.kg).replaceAll(',', ''),
      number: true,
      button: l10n.arrivedAtStore,
      check: (text) => (weightFrom(text) ?? 0) <= 0 ? l10n.enterWeight : null,
      send: (app, text) => app.receive(pickup.id, weightFrom(text)!),
      done: l10n.arrivedAtStore,
    ),
  );
}

/// The office has sent the money. The bank's number is asked for, so a payment
/// can be found again.
Future<void> showMarkPaid(BuildContext context, Pickup pickup) {
  final l10n = context.l10n;
  final key = newActionKey();
  return _ask(
    context,
    _Question(
      title: l10n.markPaid,
      help: l10n.markPaidHelp(rupees(pickup.amount), pickup.farmerName),
      label: l10n.bankReference,
      button: l10n.markPaid,
      check: (text) => text.trim().length < 4 ? l10n.enterReference : null,
      send: (app, text) => app.pay(pickup.id, text.trim(), key),
      done: l10n.farmerPaid(pickup.farmerName),
    ),
  );
}

Future<void> showCancelPickup(BuildContext context, Pickup pickup) async {
  final done = await showShineSheetBody<bool>(
    context: context,
    builder: (_) => _CancelSheet(pickup),
  );
  if (done == true && context.mounted) {
    showShineToast(context, context.l10n.pickupCancelled);
  }
}

/// A weight as people type it: `26.5`, `26,5`.
double? weightFrom(String typed) {
  final kg = double.tryParse(typed.trim().replaceAll(',', '.'));
  return kg == null || !kg.isFinite || kg < 0 ? null : kg;
}

/// The number pad with a point.
const weightKeyboard = TextInputType.numberWithOptions(decimal: true);
final weightLetters =
    FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}([.,]\d{0,2})?'));

class _Question {
  const _Question({
    required this.title,
    required this.help,
    required this.label,
    this.start = '',
    this.number = false,
    required this.button,
    required this.check,
    required this.send,
    required this.done,
  });

  final String title;
  final String help;
  final String label;
  final String start;
  final bool number;
  final String button;
  final String? Function(String text) check;
  final Future<void> Function(Procurement app, String text) send;
  final String done;
}

Future<void> _ask(BuildContext context, _Question question) async {
  final done = await showShineSheetBody<bool>(
    context: context,
    builder: (_) => _OneAnswerSheet(question),
  );
  if (done == true && context.mounted) showShineToast(context, question.done);
}

/// One field and one button.
class _OneAnswerSheet extends ConsumerStatefulWidget {
  const _OneAnswerSheet(this.question);

  final _Question question;

  @override
  ConsumerState<_OneAnswerSheet> createState() => _OneAnswerSheetState();
}

class _OneAnswerSheetState extends ConsumerState<_OneAnswerSheet> {
  final _form = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.question.start);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.question.send(ref.read(procurementProvider), _text.text);
      if (mounted) Navigator.of(context).pop(true);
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
    final q = widget.question;
    return ShineSheetBody(
      title: q.title,
      subtitle: q.help,
      footer: ShinePrimaryButton(
        label: q.button,
        isLoading: _busy,
        onPressed: _save,
      ),
      child: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            TextFormField(
              controller: _text,
              autofocus: true,
              keyboardType: q.number ? weightKeyboard : TextInputType.text,
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [if (q.number) weightLetters],
              maxLength: q.number ? null : 60,
              style: Theme.of(context).textTheme.titleLarge,
              decoration: InputDecoration(labelText: q.label, counterText: ''),
              onFieldSubmitted: (_) => _save(),
              validator: (text) => q.check(text ?? ''),
            ),
            if (_error != null)
              FriendlyErrorBanner(
                message: _error!,
                icon: Icons.error_outline_rounded,
              ),
          ],
        ),
      ),
    );
  }
}

class _CancelSheet extends ConsumerStatefulWidget {
  const _CancelSheet(this.pickup);

  final Pickup pickup;

  @override
  ConsumerState<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends ConsumerState<_CancelSheet> {
  String? _reason;
  bool _asked = false;
  bool _busy = false;
  String? _error;

  Future<void> _cancel() async {
    if (_busy) return;
    if (_reason == null) return setState(() => _asked = true);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(procurementProvider).cancel(widget.pickup.id, _reason!);
      if (mounted) Navigator.of(context).pop(true);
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
    return ShineSheetBody(
      title: l10n.cancelPickup,
      subtitle: l10n.cancelPickupHelp,
      footer: ShineSecondaryButton(
        label: l10n.cancelPickup,
        isLoading: _busy,
        onPressed: _cancel,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          ChoiceGrid<String>(
            values: [
              l10n.cancelRain,
              l10n.cancelNotReady,
              l10n.cancelNoTruck,
              l10n.cancelSoldElsewhere,
            ],
            selected: _reason,
            nameOf: (reason) => reason,
            onSelected: (reason) => setState(() => _reason = reason),
          ),
          if (_error != null || (_asked && _reason == null))
            FriendlyErrorBanner(
              message: _error ?? l10n.chooseReason,
              icon: Icons.error_outline_rounded,
            ),
        ],
      ),
    );
  }
}
