import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/providers/store_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/open_link.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/photo_gallery.dart';
import '../../../shared/widgets/send_sheet.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_image.dart';
import '../../../shared/widgets/saved_page.dart';
import '../../store/add_media_sheet.dart';

/// Photos and videos from Shine Gold, latest first. A video plays in YouTube.
///
/// Staff add to it here, and the office can take something away again.
class MediaScreen extends ConsumerWidget {
  const MediaScreen({super.key, this.isStaff = false});

  final bool isStaff;

  void _takeAway(BuildContext context, WidgetRef ref, MediaItem item) =>
      unawaited(
        showSureSheet(
          context,
          title: context.l10n.takeAway,
          help: context.l10n.takeAwayHelp,
          send: () => ref.read(storeProvider).removeMedia(item),
          done: context.l10n.takenAway,
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isAdmin = ref.watch(userRoleProvider) == UserRole.superAdmin;
    return SavedPage<List<MediaItem>>(
      title: l10n.photosAndVideos,
      main: mediaProvider,
      empty: (_, items) => items.isEmpty
          ? ShineEmptyState(
              icon: Icons.photo_library_rounded,
              title: l10n.noMedia,
              subtitle: isStaff ? l10n.noMediaStaffHelp : l10n.noMediaHelp,
            )
          : null,
      notYet: isStaff ? l10n.storeNotOn : null,
      bottom: (context, _) => isStaff
          ? BottomAction(
              child: ShinePrimaryButton(
                label: isAdmin ? l10n.addMedia : l10n.addPhotoTitle,
                icon: Icons.add_rounded,
                onPressed: () => unawaited(showAddMedia(context)),
              ),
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
                onTakeAway: isStaff && isAdmin
                    ? () => _takeAway(context, ref, item)
                    : null,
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
  const _MediaCard(this.item, {required this.onTap, this.onTakeAway});

  final MediaItem item;
  final VoidCallback onTap;
  final VoidCallback? onTakeAway;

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
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (item.title.isNotEmpty)
                            Text(item.title, style: text.titleMedium),
                          Text(
                            shortDay(context, item.postedAt),
                            style: text.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    if (onTakeAway != null)
                      IconButton(
                        tooltip: l10n.takeAway,
                        onPressed: onTakeAway,
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                  ],
                ),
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
