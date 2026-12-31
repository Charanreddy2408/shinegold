enum UserRole { executive, superAdmin }

enum FarmVisitStatus { pending, ongoing, visited, harvested, blocked }

enum VisitStatus { ongoing, completed, cancelled }

enum ExecutiveStatus { active, blocked }

enum HarvestStatus { upcoming, inProgress, completed }

enum SortOrder { nearbyToFarthest, farthestToNearby, nameAsc }

enum DashboardFilter { all, visits, onboarded }

enum Gender { male, female, other }

/// What the farm is harvested as. [apiValue] is stored as is, so it stays in
/// English whatever language the form was filled in.
enum HarvestType {
  babyFruit('Baby fruit'),
  vegetable('Vegetable'),
  fruit('Fruit'),
  vegetableAndFruit('Vegetable & Fruit');

  const HarvestType(this.apiValue);

  final String apiValue;
}

enum InteractionStatus { readyToOnboard, takingTime, uncertain }

/// How soon a prospect plans to hand the land over. Fixed buckets — the
/// executive picks what the farmer actually said, no month slider.
enum InteractionTimeline {
  oneWeek,
  twoWeeks,
  threeWeeks,
  fourWeeks,
  twoMonths,
  fourPlusMonths,
}

enum FarmHealthStatus { healthy, needsWater, needsAttention, critical, urgentVisit }

enum SyncStatus { synced, pendingSync, syncFailed }

enum QuickFarmFilter {
  all,
  toVisit,
  harvestSoon,
  recentlyVisited,
  completed,

  /// Nobody looks after it yet. Only an admin can change that.
  unassigned,
}

extension FarmHealthStatusUi on FarmHealthStatus {
  String get label {
    switch (this) {
      case FarmHealthStatus.healthy:
        return 'Healthy';
      case FarmHealthStatus.needsWater:
        return 'Needs Water';
      case FarmHealthStatus.needsAttention:
        return 'Needs Attention';
      case FarmHealthStatus.critical:
        return 'Critical';
      case FarmHealthStatus.urgentVisit:
        return 'Urgent Visit';
    }
  }
}
