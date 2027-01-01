import '../../../core/network/action_key.dart';
import '../../../core/network/all_pages.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/json_helpers.dart';
import '../../models/farmer_app.dart';
import '../../models/store.dart';
import '../contracts.dart';

class ApiMoneyDataSource implements MoneyDataSource {
  ApiMoneyDataSource(this._client);

  final DioClient _client;

  @override
  Future<List<StaffPayment>> payments() => _client.allPages(
        ApiEndpoints.payments,
        StaffPayment.fromJson,
        (payment) => payment.id,
      );

  @override
  Future<void> recordPayment(
    String farmId, {
    required int amount,
    required PaymentMethod method,
    String? reference,
    String? proofUrl,
    required String actionKey,
  }) =>
      _client.dio.post(
        ApiEndpoints.farmPayments(farmId),
        data: {
          'amount_paise': amount,
          'method': switch (method) {
            PaymentMethod.bankDeposit => 'bank_deposit',
            _ => method.name,
          },
          if (reference != null) 'reference': reference,
          if (proofUrl != null) 'proof_url': proofUrl,
        },
        options: actionOptions(actionKey),
      );

  @override
  Future<void> approve(String paymentId) =>
      _client.dio.post(ApiEndpoints.paymentStep(paymentId, 'approve'));

  @override
  Future<void> reject(String paymentId, String reason) => _client.dio.post(
        ApiEndpoints.paymentStep(paymentId, 'reject'),
        data: {'reason': reason},
      );

  @override
  Future<FarmerStanding> standing(String farmId) async {
    final response = await _client.dio.get(ApiEndpoints.farmStanding(farmId));
    return FarmerStanding.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  @override
  Future<Buyback> buyback(String farmId) async {
    final response = await _client.dio.get(ApiEndpoints.farmBuyback(farmId));
    return Buyback.fromJson(Map<String, dynamic>.from(response.data as Map));
  }

  @override
  Future<void> recordSale(
    String farmId, {
    required DateTime day,
    required String crop,
    required double kg,
    required String actionKey,
  }) =>
      _client.dio.post(
        ApiEndpoints.farmBuyback(farmId),
        data: {'sold_on': dayToApi(day), 'crop': crop, 'quantity_kg': kg},
        options: actionOptions(actionKey),
      );

  @override
  Future<void> payOut(
    String farmId, {
    required List<String> saleIds,
    required String reference,
    required String actionKey,
  }) =>
      _client.dio.post(
        ApiEndpoints.farmPayouts(farmId),
        data: {'sale_ids': saleIds, 'reference': reference},
        options: actionOptions(actionKey),
      );

  @override
  Future<void> setBuybackRate(int paise) => _client.dio.put(
        ApiEndpoints.buybackRate,
        data: {'rate_per_kg_paise': paise},
      );
}
