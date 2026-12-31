import '../../../core/network/action_key.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../models/farmer_app.dart';
import '../contracts.dart';

/// The routes are described in the backend's `docs/FARMER_APP_API.md`.
class ApiFarmerAppDataSource implements FarmerAppDataSource {
  ApiFarmerAppDataSource(this._client);

  final DioClient _client;

  Future<T> _one<T>(
    String path,
    T Function(Map<String, dynamic> json) read,
  ) async {
    final response = await _client.dio.get(path);
    return read(Map<String, dynamic>.from(response.data as Map));
  }

  Future<List<T>> _all<T>(
    String path,
    T Function(Map<String, dynamic> json) read,
    String Function(T item) idOf,
  ) =>
      fetchAllPages(
        (page) async {
          final response = await _client.dio.get(
            path,
            queryParameters: {'page': page, 'page_size': maxApiPageSize},
          );
          return parsePaginated(response.data, read);
        },
        idOf: idOf,
      );

  @override
  Future<FarmerAccount> getAccount() =>
      _one(ApiEndpoints.farmerAccount, FarmerAccount.fromJson);

  @override
  Future<FarmerBalance> getBalance() =>
      _one(ApiEndpoints.farmerBalance, FarmerBalance.fromJson);

  @override
  Future<List<Product>> listProducts() =>
      _all(ApiEndpoints.farmerProducts, Product.fromJson, (p) => p.id);

  @override
  Future<List<FarmerOrder>> listOrders() =>
      _all(ApiEndpoints.farmerOrders, FarmerOrder.fromJson, (o) => o.id);

  @override
  Future<List<FarmerPayment>> listPayments() =>
      _all(ApiEndpoints.farmerPayments, FarmerPayment.fromJson, (p) => p.id);

  @override
  Future<FarmerPayment> getPayment(String id) =>
      _one(ApiEndpoints.farmerPaymentById(id), FarmerPayment.fromJson);

  @override
  Future<FarmerPayment> startPayment(
    int amount, {
    required String actionKey,
  }) async {
    final response = await _client.dio.post(
      ApiEndpoints.farmerPayments,
      data: {'amount_paise': amount},
      options: actionOptions(actionKey),
    );
    return FarmerPayment.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<Buyback> getBuyback() =>
      _one(ApiEndpoints.farmerBuyback, Buyback.fromJson);

  @override
  Future<PointsWallet> getPoints() =>
      _one(ApiEndpoints.farmerPoints, PointsWallet.fromJson);

  @override
  Future<List<FarmReport>> listReports() =>
      _all(ApiEndpoints.farmerReports, FarmReport.fromJson, (r) => r.id);

  @override
  Future<List<MediaItem>> listMedia() =>
      _all(ApiEndpoints.media, MediaItem.fromJson, (m) => m.id);
}
