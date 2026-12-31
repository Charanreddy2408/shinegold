import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_colors.dart';
import '../widgets/shine_sheet.dart';
import '../widgets/shine_toast.dart';
import 'l10n_ext.dart';

/// Single entry point for taking or choosing a photo.
///
/// Replaces four near-identical copies that all shared the same crash: the
/// manifest declares `android.permission.CAMERA`, and Android requires a
/// declared CAMERA permission to be *granted* before it will honour
/// ACTION_IMAGE_CAPTURE. Nothing ever requested it at runtime, so tapping
/// "Take photo" threw SecurityException and killed the app — the user landed
/// on their home screen with the form gone.
class PhotoPicker {
  PhotoPicker._();

  /// Shows the source sheet, handles permissions, and returns the photo.
  ///
  /// Returns null when the user cancels or the pick fails. Never throws — a
  /// failed pick reports itself in a snackbar and leaves the caller's state
  /// untouched.
  static Future<XFile?> pick(
    BuildContext context, {
    double maxWidth = 1600,
    int imageQuality = 85,
  }) async {
    final source = await _chooseSource(context);
    if (source == null || !context.mounted) return null;

    if (source == ImageSource.camera && !await _ensureCameraPermission(context)) {
      return null;
    }

    try {
      return await ImagePicker().pickImage(
        source: source,
        maxWidth: maxWidth,
        imageQuality: imageQuality,
      );
    } on PlatformException catch (e) {
      if (context.mounted) {
        final blocked = switch (e.code) {
          'camera_access_denied' => context.l10n.cameraBlocked,
          'photo_access_denied' => context.l10n.photosBlocked,
          _ => null,
        };
        showShineToast(
          context,
          blocked ?? context.l10n.photoNotAdded,
          isError: true,
          action: blocked == null
              ? null
              : (context.l10n.settings, openAppSettings),
        );
      }
      return null;
    } catch (e) {
      if (context.mounted) {
        showShineToast(context, context.l10n.photoNotAdded, isError: true);
      }
      return null;
    }
  }

  /// Recovers a photo Android threw away when it killed the app.
  ///
  /// The camera is memory-hungry, so on low-RAM phones Android often kills the
  /// host app while it is open. Without this the capture is lost silently and
  /// looks like the app "closed for no reason". Android-only; a no-op
  /// elsewhere.
  static Future<XFile?> recoverLostPhoto() async {
    if (kIsWeb) return null;
    try {
      final response = await ImagePicker().retrieveLostData();
      if (response.isEmpty || response.file == null) return null;
      return response.file;
    } catch (_) {
      return null;
    }
  }

  static Future<ImageSource?> _chooseSource(BuildContext context) async {
    if (kIsWeb) return ImageSource.gallery;

    return showShineSheet<ImageSource>(
      context: context,
      title: context.l10n.addPhotoTitle,
      builder: (context) => Column(
        children: [
          for (final (icon, label, source) in [
            (
              Icons.photo_camera_rounded,
              context.l10n.takePhoto,
              ImageSource.camera,
            ),
            (
              Icons.photo_library_rounded,
              context.l10n.chooseFromGallery,
              ImageSource.gallery,
            ),
          ])
            ListTile(
              minTileHeight: 56,
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon, color: AppColors.leaf),
              title: Text(label),
              onTap: () => Navigator.pop(context, source),
            ),
        ],
      ),
    );
  }

  static Future<bool> _ensureCameraPermission(BuildContext context) async {
    if (kIsWeb) return true;

    var status = await Permission.camera.status;
    if (status.isGranted) return true;

    if (status.isDenied) {
      status = await Permission.camera.request();
      if (status.isGranted) return true;
    }

    if (!context.mounted) return false;

    if (status.isPermanentlyDenied) {
      showShineToast(
        context,
        context.l10n.cameraBlocked,
        isError: true,
        action: (context.l10n.settings, openAppSettings),
      );
    } else {
      showShineToast(context, context.l10n.cameraNeeded, isError: true);
    }
    return false;
  }
}
