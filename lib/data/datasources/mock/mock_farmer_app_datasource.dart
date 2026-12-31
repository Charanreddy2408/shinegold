import '../../../core/config/app_config.dart';
import '../../models/farmer_app.dart';
import '../contracts.dart';
import 'mock_farmer_seed.dart';

/// Mock mode's farmer. A payment is received the second time its page asks.
class MockFarmerAppDataSource implements FarmerAppDataSource {
  final _payments = [
    for (final p in MockFarmerSeed.payments) FarmerPayment.fromJson(p),
  ];
  final _asked = <String, int>{};
  final _keys = <String, String>{};

  Future<T> _reply<T>(T Function() make) async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    return make();
  }

  int _sum(PaymentStatus status) => _payments
      .where((p) => p.status == status)
      .fold(0, (sum, p) => sum + p.amount);

  @override
  Future<FarmerAccount> getAccount() =>
      _reply(() => FarmerAccount.fromJson(MockFarmerSeed.account));

  @override
  Future<FarmerBalance> getBalance() async => FarmerBalance(
        billed: (await listOrders()).fold(0, (sum, o) => sum + o.total),
        paid: _sum(PaymentStatus.paid),
        checking: _sum(PaymentStatus.underReview),
      );

  @override
  Future<List<Product>> listProducts() => _reply(
        () => [for (final p in MockFarmerSeed.products) Product.fromJson(p)],
      );

  @override
  Future<List<FarmerOrder>> listOrders() => _reply(
        () => [for (final o in MockFarmerSeed.orders) FarmerOrder.fromJson(o)],
      );

  @override
  Future<List<FarmerPayment>> listPayments() => _reply(() => [..._payments]);

  @override
  Future<FarmerPayment> getPayment(String id) => _reply(() {
        final i = _payments.indexWhere((p) => p.id == id);
        final payment = _payments[i];
        final asked = _asked.update(id, (n) => n + 1, ifAbsent: () => 1);
        if (payment.status != PaymentStatus.created || asked < 2) {
          return payment;
        }
        return _payments[i] = FarmerPayment(
          id: id,
          amount: payment.amount,
          status: PaymentStatus.paid,
          method: PaymentMethod.online,
          at: DateTime.now(),
          reference: 'pay_mock_$id',
        );
      });

  @override
  Future<FarmerPayment> startPayment(
    int amount, {
    required String actionKey,
  }) =>
      _reply(() {
        final id = _keys.putIfAbsent(actionKey, () => 'new${_keys.length}');
        for (final payment in _payments) {
          if (payment.id == id) return payment;
        }
        final payment = FarmerPayment(
          id: id,
          amount: amount,
          status: PaymentStatus.created,
          method: PaymentMethod.online,
          at: DateTime.now(),
          checkoutUrl: 'https://example.com/pay/$id',
        );
        _payments.insert(0, payment);
        return payment;
      });

  @override
  Future<Buyback> getBuyback() =>
      _reply(() => Buyback.fromJson(MockFarmerSeed.buyback));

  @override
  Future<PointsWallet> getPoints() =>
      _reply(() => PointsWallet.fromJson(MockFarmerSeed.points));

  @override
  Future<List<FarmReport>> listReports() => _reply(
        () => [for (final r in MockFarmerSeed.reports) FarmReport.fromJson(r)],
      );

  @override
  Future<List<MediaItem>> listMedia() => _reply(
        () => [for (final m in MockFarmerSeed.media) MediaItem.fromJson(m)],
      );
}
