import '../../core/config/app_config.dart';

/// What the server decides for every phone: a few limits, which versions of the
/// app still work, and whether it is closed for work.
class AppRemoteConfig {
  const AppRemoteConfig({
    required this.farmVisitCooldownDays,
    required this.executiveAssignmentRadiusKm,
    required this.maxVoiceNoteSeconds,
    this.minVersion,
    this.latestVersion,
    this.updateUrl,
    this.officeMobile,
    this.maintenance,
  });

  static const defaults = AppRemoteConfig(
    farmVisitCooldownDays: 30,
    executiveAssignmentRadiusKm: 70,
    maxVoiceNoteSeconds: 150,
  );

  final int farmVisitCooldownDays;
  final double executiveAssignmentRadiusKm;
  final int maxVoiceNoteSeconds;

  /// Older apps than this cannot talk to the server any more.
  final String? minVersion;
  final String? latestVersion;

  /// Where the new app is, such as the Play Store page.
  final String? updateUrl;
  final String? officeMobile;

  /// Not null while Shine Gold is closed for work.
  final Maintenance? maintenance;

  bool get isOutdated => isOlder(AppConfig.version, minVersion);
  bool get hasUpdate => isOlder(AppConfig.version, latestVersion);

  factory AppRemoteConfig.fromJson(Map<String, dynamic> json) =>
      AppRemoteConfig(
        farmVisitCooldownDays: json['farm_visit_cooldown_days'] as int? ??
            defaults.farmVisitCooldownDays,
        executiveAssignmentRadiusKm:
            (json['executive_assignment_radius_km'] as num?)?.toDouble() ??
                defaults.executiveAssignmentRadiusKm,
        maxVoiceNoteSeconds: json['max_voice_note_seconds'] as int? ??
            defaults.maxVoiceNoteSeconds,
        minVersion: json['min_app_version'] as String?,
        latestVersion: json['latest_app_version'] as String?,
        updateUrl: json['update_url'] as String?,
        officeMobile: json['office_mobile_number'] as String?,
        maintenance: switch (json['maintenance']) {
          final Map<String, dynamic> work => Maintenance(
              message: work['message'] as String?,
              until: DateTime.tryParse('${work['until']}'),
            ),
          _ => null,
        },
      );
}

class Maintenance {
  const Maintenance({this.message, this.until});

  final String? message;
  final DateTime? until;
}

/// Whether version [mine] comes before [other]: `1.0.9` is older than `1.0.18`.
/// Unreadable versions are never too old: a typing mistake on the server must
/// not lock everybody out.
bool isOlder(String mine, String? other) {
  List<int>? parts(String? text) {
    final numbers = text?.split('+').first.split('.').map(int.tryParse);
    return numbers == null || numbers.contains(null)
        ? null
        : numbers.nonNulls.toList();
  }

  final (a, b) = (parts(mine), parts(other));
  if (a == null || b == null) return false;
  for (var i = 0; i < 3; i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x < y;
  }
  return false;
}
