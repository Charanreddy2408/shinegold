import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';
import '../providers/repository_providers.dart';
import '../utils/l10n_ext.dart';
import '../utils/photo_picker.dart';
import 'shine_toast.dart';
import 'user_avatar.dart';

/// Your own photo. Tapping it takes or chooses another, which shows at once
/// while it is being sent.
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
    return Semantics(
      button: true,
      label: context.l10n.changePhoto,
      excludeSemantics: true,
      onTap: sending == null ? _change : null,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          if (sending == null)
            UserAvatar(
              name: user?.name ?? '',
              photoUrl: user?.profilePhotoUrl,
              radius: radius,
            )
          else
            CircleAvatar(
              radius: radius,
              backgroundImage: MemoryImage(sending),
            ),
          DecoratedBox(
            decoration: const ShapeDecoration(
              color: AppColors.leaf,
              shape: CircleBorder(
                side: BorderSide(color: AppColors.canvas, width: 3),
              ),
            ),
            child: SizedBox.square(
              dimension: 34,
              child: sending == null
                  ? const Icon(
                      Icons.photo_camera_rounded,
                      color: Colors.white,
                      size: 18,
                    )
                  : const Padding(
                      padding: EdgeInsets.all(9),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(onTap: sending == null ? _change : null),
            ),
          ),
        ],
      ),
    );
  }
}
