import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../utils/geocoding_service.dart';
import '../utils/l10n_ext.dart';

/// The places a search found, or why it found nothing.
class PlaceResults extends StatelessWidget {
  const PlaceResults({
    super.key,
    required this.places,
    required this.onChosen,
    this.nothingFound,
    this.failed,
  });

  final Future<List<GeocodingResult>> places;
  final ValueChanged<GeocodingResult> onChosen;

  /// What to say instead of pointing at the map.
  final String? nothingFound;
  final String? failed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: AppColors.surfaceCard,
      shape: AppTheme.shape(
        AppSpacing.radiusLg,
        side: const BorderSide(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: FutureBuilder(
        future: places,
        builder: (context, found) {
          if (found.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          final list = found.data ?? const [];
          if (list.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  found.hasError
                      ? failed ?? l10n.locationSearchFailed
                      : nothingFound ?? l10n.noPlaceFound,
                ),
              ),
            );
          }
          return ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (_, i) {
              final [name, ...rest] = list[i].displayName.split(', ');
              return ListTile(
                minTileHeight: 56,
                title: Text(name),
                subtitle: rest.isEmpty ? null : Text(rest.join(', ')),
                onTap: () => onChosen(list[i]),
              );
            },
          );
        },
      ),
    );
  }
}
