import 'dio_client.dart';
import 'json_helpers.dart';

extension AllPages on DioClient {
  /// A whole list from the server, however many pages it takes.
  Future<List<T>> allPages<T>(
    String path,
    T Function(Map<String, dynamic> json) read,
    String Function(T item) idOf,
  ) =>
      fetchAllPages(
        (page) async {
          final response = await dio.get(
            path,
            queryParameters: {'page': page, 'page_size': maxApiPageSize},
          );
          return parsePaginated(response.data, read);
        },
        idOf: idOf,
      );
}
