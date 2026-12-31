import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../models/executive.dart';
import '../contracts.dart';

class ApiExecutiveDataSource implements ExecutiveDataSource {
  ApiExecutiveDataSource(this._client);

  final DioClient _client;

  @override
  Future<List<Executive>> list() async {
    return fetchAllPages(
      (page) async {
        final response = await _client.dio.get(
          ApiEndpoints.users,
          queryParameters: {'page': page, 'page_size': maxApiPageSize},
        );
        return parsePaginated(response.data, Executive.fromJson);
      },
      idOf: (executive) => executive.id,
    );
  }

  @override
  Future<Executive> getById(String id) async {
    final response = await _client.dio.get(ApiEndpoints.userById(id));
    return Executive.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<Executive> create(CreateExecutiveRequest request) async {
    final response = await _client.dio.post(
      ApiEndpoints.users,
      data: {
        'name': request.name,
        'mobile_number': request.mobile,
        'password': request.password,
        'address': request.address,
        'role': 'executive',
        if (request.homeLat != null) 'home_lat': request.homeLat,
        if (request.homeLng != null) 'home_lng': request.homeLng,
      },
    );
    final data = response.data as Map<String, dynamic>;
    return Executive(
      id: data['id']?.toString() ?? '',
      employeeId: data['employee_id'] as String? ?? '',
      name: data['name'] as String? ?? request.name,
      mobile: request.mobile,
    );
  }

  @override
  Future<void> setBlocked(String id, {required bool blocked}) =>
      _client.dio.patch(
        ApiEndpoints.blockUser(id),
        data: {'is_blocked': blocked},
      );
}
