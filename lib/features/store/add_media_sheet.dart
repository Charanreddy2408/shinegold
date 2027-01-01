import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/action_key.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/repository_providers.dart';
import '../../shared/providers/store_data.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/photo_picker.dart';
import '../../shared/utils/sent_photos.dart';
import '../../shared/widgets/choice_grid.dart';
import '../../shared/widgets/photo_grid.dart';
import '../../shared/widgets/send_sheet.dart';

Future<void> showAddMedia(BuildContext context) => openSendSheet(
      context,
      const _AddMediaSheet(),
      done: context.l10n.farmersSeeIt,
    );

final _youTube = RegExp(
  r'^https://((www\.|m\.)?youtube\.com|youtu\.be)/\S+$',
  caseSensitive: false,
);

/// A photo from the phone, or for the office a video that is on YouTube.
class _AddMediaSheet extends ConsumerStatefulWidget {
  const _AddMediaSheet();

  @override
  ConsumerState<_AddMediaSheet> createState() => _AddMediaSheetState();
}

class _AddMediaSheetState extends ConsumerState<_AddMediaSheet> {
  final _title = TextEditingController();
  final _link = TextEditingController();
  final _photos = <XFile>[];
  final _sent = SentPhotos();
  final _actionKey = newActionKey();
  bool _isVideo = false;

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final photo = await PhotoPicker.pick(context);
    if (photo != null && mounted) setState(() => _photos.add(photo));
  }

  Future<void> _send() async {
    final url = _isVideo
        ? _link.text.trim()
        : (await _sent.send(
            ref.read(uploadServiceProvider),
            _photos,
            'media_photo',
          ))
            .first;
    final title = _title.text.trim();
    await ref.read(storeProvider).addMedia(
          isVideo: _isVideo,
          url: url,
          title: title.isEmpty ? null : title,
          actionKey: _actionKey,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isAdmin = ref.watch(userRoleProvider) == UserRole.superAdmin;
    return SendSheet(
      title: isAdmin ? l10n.addMedia : l10n.addPhotoTitle,
      help: l10n.mediaLine,
      button: l10n.showToFarmers,
      problem: () => _isVideo
          ? (_youTube.hasMatch(_link.text.trim()) ? null : l10n.enterVideoLink)
          : (_photos.isEmpty ? l10n.choosePhotoFirst : null),
      send: _send,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          if (isAdmin)
            ChoiceGrid<bool>(
              values: const [false, true],
              selected: _isVideo,
              nameOf: (isVideo) => isVideo ? l10n.youtubeVideo : l10n.photo,
              onSelected: (isVideo) => setState(() => _isVideo = isVideo),
            ),
          if (_isVideo)
            TextField(
              controller: _link,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.videoLink,
                hintText: 'https://youtu.be/…',
              ),
            )
          else
            PhotoGrid(
              photos: _photos,
              max: 1,
              side: 0,
              onAdd: () => unawaited(_addPhoto()),
              onRemove: (i) => setState(() => _photos.removeAt(i)),
            ),
          TextField(
            controller: _title,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.optionalField(l10n.titleInput),
              counterText: '',
            ),
          ),
        ],
      ),
    );
  }
}
