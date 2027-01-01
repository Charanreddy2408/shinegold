import 'package:flutter/material.dart';

import '../../core/network/action_key.dart';
import '../../data/models/pickup.dart';
import '../../shared/providers/procurement_data.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/utils/number_input.dart';
import '../../shared/widgets/send_sheet.dart';

/// The load is at the store: weighed again, so what was lost on the road shows.
Future<void> showArrivedAtStore(BuildContext context, Pickup pickup) {
  final l10n = context.l10n;
  return openSendSheet(
    context,
    AskSheet(
      title: l10n.arrivedAtStore,
      help: l10n.storeHelp(kilos(pickup.kg)),
      label: l10n.weightAtStore,
      start: kilos(pickup.kg).replaceAll(',', ''),
      letters: weightLetters,
      check: (text) => (weightFrom(text) ?? 0) <= 0 ? l10n.enterWeight : null,
      send: (ref, text) =>
          ref.read(procurementProvider).receive(pickup.id, weightFrom(text)!),
    ),
    done: l10n.arrivedAtStore,
  );
}

/// The office has sent the money. The bank's number is asked for, so a payment
/// can be found again.
Future<void> showMarkPaid(BuildContext context, Pickup pickup) {
  final l10n = context.l10n;
  final key = newActionKey();
  return openSendSheet(
    context,
    AskSheet(
      title: l10n.markPaid,
      help: l10n.markPaidHelp(rupees(pickup.amount), pickup.farmerName),
      label: l10n.bankReference,
      slide: true,
      check: (text) => text.trim().length < 4 ? l10n.enterReference : null,
      send: (ref, text) =>
          ref.read(procurementProvider).pay(pickup.id, text, key),
    ),
    done: l10n.farmerPaid(pickup.farmerName),
  );
}

Future<void> showCancelPickup(BuildContext context, Pickup pickup) {
  final l10n = context.l10n;
  return openSendSheet(
    context,
    ReasonSheet(
      title: l10n.cancelPickup,
      help: l10n.cancelPickupHelp,
      reasons: [
        l10n.cancelRain,
        l10n.cancelNotReady,
        l10n.cancelNoTruck,
        l10n.cancelSoldElsewhere,
      ],
      send: (ref, reason) =>
          ref.read(procurementProvider).cancel(pickup.id, reason),
    ),
    done: l10n.pickupCancelled,
  );
}
