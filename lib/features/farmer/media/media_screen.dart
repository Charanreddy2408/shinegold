import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/open_link.dart';
import '../../../shared/widgets/photo_gallery.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_image.dart';
import '../../../shared/widgets/saved_page.dart';

/// Photos and videos from Shine Gold, latest first. A video plays in YouTube.
class MediaScreen extends StatelessWidget {
  const MediaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SavedPage<List<MediaItem>>(
      title: l10n.photosAndVideos,
      main: mediaProvider,
      empty: (_, items) => items.isEmpty
          ? ShineEmptyState(
              icon: Icons.photo_library_rounded,
              title: l10n.noMedia,
              subtitle: l10n.noMediaHelp,
            )
          : null,
      children: (context, items) {
        final photos = [
          for (final item in items)
            if (!item.isVideo) item.url,
        ];
        return [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: _MediaCard(
                item,
                onTap: () => item.isVideo
                    ? openLink(context, item.url)
                    : showPhotoGallery(
                        context,
                        urls: photos,
                        initialIndex: photos.indexOf(item.url),
                      ),
              ),
            ),
        ];
      },
    );
  }
}

class _MediaCard extends StatelessWidget {
  const _MediaCard(this.item, {required this.onTap});

  final MediaItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final sign = Center(
      child: item.isVideo
          ? const DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: AppColors.cardShadow,
              ),
              child: SizedBox.square(
                dimension: 64,
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 40,
                  color: AppColors.leaf,
                ),
              ),
            )
          : const Icon(Icons.photo_rounded, size: 48, color: Colors.white),
    );
    final picture = item.previewUrl ?? (item.isVideo ? null : item.url);
    return ShineCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: picture == null
                ? DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: ShineImage.outOfFocus,
                    ),
                    child: sign,
                  )
                : ShineImage(url: picture, radius: 0, placeholder: sign),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.title.isNotEmpty)
                  Text(item.title, style: text.titleMedium),
                Text(shortDay(context, item.postedAt), style: text.bodyMedium),
                if (item.isVideo)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Row(
                      spacing: AppSpacing.sm,
                      children: [
                        const Icon(
                          Icons.play_arrow_rounded,
                          color: AppColors.leaf,
                        ),
                        Expanded(
                          child: Text(
                            l10n.playVideo,
                            style: text.labelLarge
                                ?.copyWith(color: AppColors.leaf),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
