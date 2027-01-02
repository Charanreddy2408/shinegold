import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/enums.dart';
import '../../data/models/interaction.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/providers/admin_data.dart';
import '../../shared/providers/auth_provider.dart';

/// Who added which lead, for an admin. Executives only have their own.
class LeadPeople {
  const LeadPeople({
    required this.isAdmin,
    required this.me,
    this.names = const {},
    this.photos = const {},
  });

  final bool isAdmin;
  final String me;

  /// By their id.
  final Map<String, String> names;
  final Map<String, String?> photos;

  /// Only the person who added a lead changes it. An admin reads the others.
  bool mayChange(FarmerInteraction lead) =>
      !isAdmin || lead.executiveId == me;

  /// Null for an executive, and for somebody who has left the team.
  String? name(FarmerInteraction lead) =>
      isAdmin && lead.executiveId != me ? names[lead.executiveId] : null;

  String? line(AppLocalizations l10n, FarmerInteraction lead) {
    if (!isAdmin) return null;
    if (lead.executiveId == me) return l10n.leadByYou;
    final name = this.name(lead);
    return name == null ? null : l10n.leadBy(name);
  }
}

final leadPeopleProvider = Provider<LeadPeople>((ref) {
  final user = ref.watch(currentUserProvider);
  final isAdmin = user?.role == UserRole.superAdmin;
  final team = isAdmin ? ref.watch(teamProvider).data : null;
  return LeadPeople(
    isAdmin: isAdmin,
    me: user?.id ?? '',
    names: {for (final e in team ?? const []) e.id: e.name},
    photos: {for (final e in team ?? const []) e.id: e.profilePhotoUrl},
  );
});
