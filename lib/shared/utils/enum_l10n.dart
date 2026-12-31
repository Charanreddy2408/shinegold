import '../../data/models/enums.dart';
import '../../l10n/app_localizations.dart';

/// Words shown for each status, in the person's language.
extension FarmHealthStatusL10n on FarmHealthStatus {
  String localized(AppLocalizations l10n) => switch (this) {
        FarmHealthStatus.healthy => l10n.healthHealthy,
        FarmHealthStatus.needsWater => l10n.healthNeedsWater,
        FarmHealthStatus.needsAttention => l10n.healthNeedsAttention,
        FarmHealthStatus.critical => l10n.healthCritical,
        FarmHealthStatus.urgentVisit => l10n.healthUrgentVisit,
      };
}

extension SyncStatusL10n on SyncStatus {
  String localized(AppLocalizations l10n) => switch (this) {
        SyncStatus.synced => l10n.syncSynced,
        SyncStatus.pendingSync => l10n.pendingSync,
        SyncStatus.syncFailed => l10n.syncFailed,
      };
}

extension QuickFarmFilterL10n on QuickFarmFilter {
  String localized(AppLocalizations l10n) => switch (this) {
        QuickFarmFilter.all => l10n.all,
        QuickFarmFilter.toVisit => l10n.filterToVisit,
        QuickFarmFilter.harvestSoon => l10n.harvestSoon,
        QuickFarmFilter.recentlyVisited => l10n.filterRecentlyVisited,
        QuickFarmFilter.completed => l10n.completed,
        QuickFarmFilter.unassigned => l10n.filterNoExecutive,
      };
}

extension GenderL10n on Gender {
  String localized(AppLocalizations l10n) => switch (this) {
        Gender.male => l10n.male,
        Gender.female => l10n.female,
        Gender.other => l10n.other,
      };
}

extension InteractionStatusL10n on InteractionStatus {
  String localized(AppLocalizations l10n) => switch (this) {
        InteractionStatus.readyToOnboard => l10n.interactionReady,
        InteractionStatus.takingTime => l10n.interactionTakingTime,
        InteractionStatus.uncertain => l10n.interactionUncertain,
      };
}

extension HarvestStatusL10n on HarvestStatus {
  String localized(AppLocalizations l10n) => switch (this) {
        HarvestStatus.upcoming => l10n.harvestUpcoming,
        HarvestStatus.inProgress => l10n.visitInProgress,
        HarvestStatus.completed => l10n.completed,
      };
}

extension HarvestTypeL10n on HarvestType {
  String localized(AppLocalizations l10n) => switch (this) {
        HarvestType.babyFruit => l10n.harvestTypeBabyFruit,
        HarvestType.vegetable => l10n.harvestTypeVegetable,
        HarvestType.fruit => l10n.harvestTypeFruit,
        HarvestType.vegetableAndFruit => l10n.harvestTypeVegetableAndFruit,
      };
}

/// A stored harvest type in the person's language. Older farms have free text,
/// shown as it was typed, and some have a date there by mistake, left out.
String harvestTypeText(AppLocalizations l10n, String stored) {
  final text = stored.trim();
  for (final type in HarvestType.values) {
    if (type.apiValue.toLowerCase() == text.toLowerCase()) {
      return type.localized(l10n);
    }
  }
  return RegExp(r'^\d').hasMatch(text) ? '' : text;
}
