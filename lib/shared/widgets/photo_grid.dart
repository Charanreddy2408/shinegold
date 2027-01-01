import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../utils/l10n_ext.dart';
import 'photo_gallery.dart';
import 'corners.dart';

/// Photos about to be sent, with a tile to add another until there are [max].
class PhotoGrid extends StatelessWidget {
  const PhotoGrid({
    super.key,
    required this.photos,
    required this.max,
    required this.onAdd,
    required this.onRemove,
    this.side = AppSpacing.lg,
  });

  final List<XFile> photos;
  final int max;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  /// Zero where the page around it already keeps clear of the edge.
  final double side;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: side),
        child: GridView.extent(
          maxCrossAxisExtent: 140,
          mainAxisSpacing: AppSpacing.sm,
          crossAxisSpacing: AppSpacing.sm,
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final (i, photo) in photos.indexed)
              PhonePhoto(
                key: ValueKey(photo.path),
                file: photo,
                label: context.l10n.photoNumber(i + 1, photos.length),
                onTap: () => showPhotoGallery(
                  context,
                  urls: [for (final p in photos) p.path],
                  initialIndex: i,
                ),
                onRemove: () => onRemove(i),
              ),
            if (photos.length < max) _AddPhoto(onTap: onAdd),
          ],
        ),
      );
}

class _AddPhoto extends StatelessWidget {
  const _AddPhoto({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: Material(
          color: AppColors.leafSoft,
          shape: AppTheme.shape(Corners.of(context, AppSpacing.radiusMd)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo_rounded, color: AppColors.leaf),
                  const SizedBox(height: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      context.l10n.addPhotoTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(color: AppColors.leaf),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// A photo still on the phone, read once and decoded at the size it is shown.
class PhonePhoto extends StatefulWidget {
  const PhonePhoto({
    super.key,
    required this.file,
    required this.label,
    this.onTap,
    this.onRemove,
  });

  final XFile file;
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  State<PhonePhoto> createState() => _PhonePhotoState();
}

class _PhonePhotoState extends State<PhonePhoto> {
  late final Future<Uint8List> _bytes = widget.file.readAsBytes();

  @override
  Widget build(BuildContext context) {
    final width = (140 * MediaQuery.devicePixelRatioOf(context)).round();
    const broken = Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        color: AppColors.textMuted,
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(
            Corners.of(context, AppSpacing.radiusMd),
          ),
          child: ColoredBox(
            color: AppColors.leafSoft,
            child: FutureBuilder<Uint8List>(
              future: _bytes,
              builder: (_, read) => read.hasError
                  ? broken
                  : !read.hasData
                      ? const SizedBox.shrink()
                      : Image.memory(
                          read.data!,
                          fit: BoxFit.cover,
                          cacheWidth: width,
                          semanticLabel: widget.label,
                          errorBuilder: (_, __, ___) => broken,
                        ),
            ),
          ),
        ),
        if (widget.onTap != null) GestureDetector(onTap: widget.onTap),
        if (widget.onRemove != null)
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: IconButton(
              onPressed: widget.onRemove,
              tooltip: context.l10n.removePhoto,
              icon: const DecoratedBox(
                decoration:
                    BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.xs),
                  child:
                      Icon(Icons.close_rounded, size: 16, color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
