import 'package:image_picker/image_picker.dart';

import '../../core/network/upload_service.dart';

/// Sends the photos of a form and remembers which are there already, so trying
/// again after a bad moment does not send them twice.
class SentPhotos {
  final _addresses = <String, String>{};

  Future<List<String>> send(
    UploadService uploads,
    List<XFile> photos,
    String context,
  ) async =>
      [
        for (final photo in photos)
          _addresses[photo.path] ??=
              await uploads.uploadXFile(file: photo, context: context),
      ];
}
