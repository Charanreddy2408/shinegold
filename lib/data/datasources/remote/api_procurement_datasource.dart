import '../../../core/network/action_key.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../models/pickup.dart';
import '../contracts.dart';

class ApiProcurementDataSource implements ProcurementDataSource {
  ApiProcurementDataSource(this._client);

  final DioClient _client;

  Future<List<Pickup>> _all(String path) => fetchAllPages(
        (page) async {
          final response = await _client.dio.get(
            path,
            queryParameters: {'page': page, 'page_size': maxApiPageSize},
          );
          return parsePaginated(response.data, Pickup.fromJson);
        },
        idOf: (pickup) => pickup.id,
      );

  @override
  Future<List<Pickup>> list() => _all(ApiEndpoints.procurement);

  @override
  Future<List<Pickup>> listForFarmer() => _all(ApiEndpoints.farmerPickups);

  @override
  Future<List<CropRate>> rates() async {
    final response = await _client.dio.get(ApiEndpoints.procurementRates);
    return parsePaginated(response.data, CropRate.fromJson).items;
  }

  @override
  Future<Pickup> plan({
    required String farmId,
    required String crop,
    required DateTime day,
    required double expectedKg,
    String note = '',
    required String actionKey,
  }) async {
    final response = await _client.dio.post(
      ApiEndpoints.procurement,
      data: {
        'farm_id': farmId,
        'crop': crop,
        'pickup_date': day.toIso8601String().split('T').first,
        'expected_kg': expectedKg,
        if (note.isNotEmpty) 'note': note,
      },
      options: actionOptions(actionKey),
    );
    return Pickup.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  @override
  Future<void> weigh(
    String id,
    Weighing weighing, {
    required String actionKey,
  }) =>
      _client.dio.post(
        ApiEndpoints.procurementStep(id, 'weigh'),
        data: weighing.toJson(),
        options: actionOptions(actionKey),
      );

  @override
  Future<void> receive(String id, double kg) => _client.dio.post(
        ApiEndpoints.procurementStep(id, 'receive'),
        data: {'received_kg': kg},
      );

  @override
  Future<void> cancel(String id, String reason) => _client.dio.post(
        ApiEndpoints.procurementStep(id, 'cancel'),
        data: {'reason': reason},
      );

  @override
  Future<void> pay(
    String id,
    String reference, {
    required String actionKey,
  }) =>
      _client.dio.post(
        ApiEndpoints.procurementStep(id, 'pay'),
        data: {'reference': reference},
        options: actionOptions(actionKey),
      );

  @override
  Future<void> setRate(CropRate rate) =>
      _client.dio.put(ApiEndpoints.procurementRates, data: rate.toJson());
}
