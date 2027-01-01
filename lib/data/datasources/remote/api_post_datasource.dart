import '../../../core/network/action_key.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../models/farmer_app.dart';
import '../contracts.dart';

class ApiPostDataSource implements PostDataSource {
  ApiPostDataSource(this._client);

  final DioClient _client;

  @override
  Future<void> addReport(
    String farmId, {
    required ReportKind kind,
    required DateTime day,
    String? note,
    required List<String> photoUrls,
    required String actionKey,
  }) =>
      _client.dio.post(
        ApiEndpoints.farmReports(farmId),
        data: {
          'kind': kind.name,
          'taken_on': dayToApi(day),
          if (note != null) 'note': note,
          'files': [
            for (final url in photoUrls) {'url': url, 'kind': 'image'},
          ],
        },
        options: actionOptions(actionKey),
      );

  @override
  Future<void> addMedia({
    required bool isVideo,
    required String url,
    String? title,
    required String actionKey,
  }) =>
      _client.dio.post(
        ApiEndpoints.media,
        data: {
          'kind': isVideo ? 'video' : 'photo',
          'url': url,
          if (title != null) 'title': title,
        },
        options: actionOptions(actionKey),
      );

  @override
  Future<void> removeMedia(String id) =>
      _client.dio.delete(ApiEndpoints.mediaById(id));
}
