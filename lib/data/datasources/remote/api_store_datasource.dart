import '../../../core/network/action_key.dart';
import '../../../core/network/all_pages.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../models/farmer_app.dart';
import '../../models/store.dart';
import '../contracts.dart';

class ApiStoreDataSource implements StoreDataSource {
  ApiStoreDataSource(this._client);

  final DioClient _client;

  @override
  Future<List<Product>> products() => _client.allPages(
        ApiEndpoints.products,
        Product.fromJson,
        (product) => product.id,
      );

  @override
  Future<Product> addProduct(
    ProductDraft draft, {
    required String actionKey,
  }) async {
    final response = await _client.dio.post(
      ApiEndpoints.products,
      data: draft.toJson(),
      options: actionOptions(actionKey),
    );
    return Product.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  @override
  Future<void> changeProduct(String id, Map<String, dynamic> fields) =>
      _client.dio.patch(ApiEndpoints.productById(id), data: fields);

  @override
  Future<List<StaffOrder>> orders() => _client.allPages(
        ApiEndpoints.orders,
        StaffOrder.fromJson,
        (order) => order.id,
      );

  @override
  Future<StaffOrder> placeOrder({
    required String farmId,
    required OrderDraft draft,
    required String actionKey,
  }) async {
    final response = await _client.dio.post(
      ApiEndpoints.orders,
      data: {
        'farm_id': farmId,
        'items': [
          for (final MapEntry(key: product, value: count)
              in draft.counts.entries)
            {'product_id': product.id, 'quantity': count},
        ],
        'discount_paise': draft.discount,
        'points_to_use': draft.points,
      },
      options: actionOptions(actionKey),
    );
    return StaffOrder.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  @override
  Future<void> setOrderStatus(String id, OrderStatus status) =>
      _client.dio.patch(
        ApiEndpoints.orderById(id),
        data: {'status': status.name},
      );
}
