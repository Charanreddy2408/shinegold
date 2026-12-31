import '../../../data/models/pickup.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/utils/money.dart';

/// What has to be done with a load at each stage.
String stageToDo(AppLocalizations l10n, PickupStage stage) => switch (stage) {
      PickupStage.planned => l10n.toWeigh,
      PickupStage.weighed => l10n.toStore,
      PickupStage.received => l10n.toPay,
      PickupStage.paid => l10n.stagePaid,
      PickupStage.cancelled => l10n.cancelledLabel,
    };

/// About how many crates [kg] of a crop fill, at 25 kg each.
int cratesFor(double kg) => (kg / 25).ceil();

/// The slip as a message, for a farmer without the app.
String slipMessage(AppLocalizations l10n, Pickup pickup) {
  final w = pickup.weighing!;
  return l10n.slipMessage(
    pickup.number,
    pickup.farmerName,
    pickup.crop,
    kilos((w.paidKg * 10).round() / 10),
    w.grade.letter,
    w.rate == 0 ? l10n.priceToCome : rupees(w.rate),
    pickup.amount == 0 ? l10n.priceToCome : rupees(pickup.amount),
  );
}
