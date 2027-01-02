import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../providers/auth_provider.dart';
import '../providers/repository_providers.dart';
import '../utils/l10n_ext.dart';
import '../utils/photo_picker.dart';
import 'person_photo.dart';
import 'shine_toast.dart';
import 'sun_loader.dart';

/// Your own photo. The camera on it takes or chooses another, which shows at
/// once while it is being sent.
class ProfilePhotoEditor extends ConsumerStatefulWidget {
  const ProfilePhotoEditor({super.key, this.radius = 44});

  final double radius;

  @override
  ConsumerState<ProfilePhotoEditor> createState() => _ProfilePhotoEditorState();
}

class _ProfilePhotoEditorState extends ConsumerState<ProfilePhotoEditor> {
  Uint8List? _sending;

  Future<void> _change() async {
    final photo = await PhotoPicker.pick(context, maxWidth: 1200);
    if (photo == null) return;
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    setState(() => _sending = bytes);
    try {
      final url = await ref
          .read(uploadServiceProvider)
          .uploadXFile(file: photo, context: 'profile_photo');
      await ref
          .read(authRepositoryProvider)
          .updateProfile(profilePhotoUrl: url);
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) showShineToast(context, context.l10n.profilePhotoUpdated);
    } catch (e) {
      if (mounted) showShineToast(context, formatApiError(e), isError: true);
    } finally {
      if (mounted) setState(() => _sending = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final radius = widget.radius;
    final sending = _sending;
    final url = user?.profilePhotoUrl;
    // A photo opens large, and the camera on it takes another. Without one the
    // whole circle is the camera.
    final opens = sending == null && PersonPhoto.canOpen(url);
    final camera = DecoratedBox(
      decoration: const ShapeDecoration(
        color: AppColors.leaf,
        shape: CircleBorder(
          side: BorderSide(color: AppColors.surfaceCard, width: 3),
        ),
      ),
      child: SizedBox.square(
        dimension: 32,
        child: sending == null
            ? const Icon(
                Icons.photo_camera_rounded,
                color: Colors.white,
                size: 16,
              )
            : const Center(child: SunLoader(size: 20, color: Colors.white)),
      ),
    );
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        if (sending == null)
          PersonPhoto(
            name: user?.name ?? '',
            photoUrl: url,
            radius: radius,
            onChange: _change,
          )
        else
          CircleAvatar(
            radius: radius,
            backgroundImage: MemoryImage(sending),
          ),
        if (!opens) camera,
        Positioned(
          left: opens ? null : 0,
          top: opens ? null : 0,
          right: 0,
          bottom: 0,
          child: Semantics(
            button: true,
            label: context.l10n.changePhoto,
            excludeSemantics: true,
            onTap: sending == null ? _change : null,
            child: opens
                // Larger than it looks, for a thumb.
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _change,
                    child: SizedBox.square(
                      dimension: AppSpacing.touchTarget,
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: camera,
                      ),
                    ),
                  )
                : Material(
                    type: MaterialType.transparency,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(onTap: sending == null ? _change : null),
                  ),
          ),
        ),
      ],
    );
  }
}
