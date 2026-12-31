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
        QuickFarmFilter.nearby => l10n.filterNearby,
        QuickFarmFilter.pending => l10n.pending,
        QuickFarmFilter.harvestSoon => l10n.harvestSoon,
        QuickFarmFilter.recentlyVisited => l10n.filterRecentlyVisited,
        QuickFarmFilter.completed => l10n.completed,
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
