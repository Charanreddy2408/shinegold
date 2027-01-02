import '../../../core/network/action_key.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../models/enums.dart';
import '../../models/interaction.dart';
import '../contracts.dart';

class ApiInteractionDataSource implements InteractionDataSource {
  ApiInteractionDataSource(this._client);

  final DioClient _client;

  @override
  Future<List<FarmerInteraction>> listAll() => fetchAllPages(
        (page) async {
          final response = await _client.dio.get(
            ApiEndpoints.interactions,
            queryParameters: queryParams({
              'page': page,
              'page_size': maxApiPageSize,
            }),
          );
          return parsePaginated(response.data, FarmerInteraction.fromJson);
        },
        idOf: (lead) => lead.id,
      );

  @override
  Future<List<FarmerInteraction>> listMine({
    String? search,
    InteractionStatus? status,
  }) =>
      fetchAllPages(
        (page) async {
          final response = await _client.dio.get(
            ApiEndpoints.myInteractions,
            queryParameters: queryParams({
              'search': search,
              'status': status == null ? null : interactionStatusToApi(status),
              'page': page,
              'page_size': maxApiPageSize,
            }),
          );
          return parsePaginated(response.data, FarmerInteraction.fromJson);
        },
        idOf: (lead) => lead.id,
      );

  @override
  Future<FarmerInteraction> create(
    CreateInteractionRequest request, {
    String? actionKey,
  }) async {
    final response = await _client.dio.post(
      ApiEndpoints.interactions,
      data: request.toJson(),
      options: actionOptions(actionKey),
    );
    return FarmerInteraction.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<FarmerInteraction> update(
    String id,
    UpdateInteractionRequest request,
  ) async {
    final response = await _client.dio.patch(
      ApiEndpoints.interactionById(id),
      data: request.toJson(),
    );
    return FarmerInteraction.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<FarmerInteraction?> getById(String id) async {
    final response = await _client.dio.get(ApiEndpoints.interactionById(id));
    return FarmerInteraction.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }
}
