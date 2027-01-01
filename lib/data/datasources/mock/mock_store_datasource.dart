import '../../../core/config/app_config.dart';
import '../../models/farmer_app.dart';
import '../../models/store.dart';
import '../contracts.dart';
import 'mock_farmer_seed.dart';
import 'mock_seed_data.dart';

/// Made-up orders and money for mock mode. All three parts share one shop, so
/// a payment that is approved also shows on the order.
class MockStoreDataSource
    implements StoreDataSource, MoneyDataSource, PostDataSource {
  late final List<StaffOrder> _orders = _seedOrders();
  late final List<StaffPayment> _payments = _seedPayments();
  final _products = [
    for (final p in MockFarmerSeed.products) Product.fromJson(p),
  ];
  final _sales = <String, Buyback>{};

  static Future<T> _reply<T>(T Function() make) async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    return make();
  }

  static DateTime _ago(int days) =>
      DateTime.now().subtract(Duration(days: days));

  List<StaffOrder> _seedOrders() {
    final farms = MockSeedData.farms;
    StaffOrder at(
      int number,
      int farm,
      int days,
      OrderStatus status,
      Map<int, int> counts, {
      int discount = 0,
      int? paid,
    }) {
      final from = farms[farm % farms.length];
      final items = [
        for (final MapEntry(key: product, value: count) in counts.entries)
          _item(_products[product], count),
      ];
      final subtotal = items.fold(0, (sum, item) => sum + item.total);
      return StaffOrder(
        bill: FarmerOrder(
          id: 'order-$number',
          number: 'SG-$number',
          placedAt: _ago(days),
          status: status,
          items: items,
          subtotal: subtotal,
          discount: discount,
          pointsUsed: 0,
          pointsValue: 0,
          total: subtotal - discount,
          paid: paid ?? subtotal - discount,
        ),
        farmId: from.id,
        farmName: from.name,
        farmerName: from.farmer.name,
        farmerMobile: from.farmer.mobile,
        placedBy: from.assignedExecutiveName,
      );
    }

    return [
      at(1051, 0, 0, OrderStatus.placed, {1: 6, 0: 2}, paid: 0),
      at(1050, 2, 1, OrderStatus.placed, {3: 4}, paid: 0),
      at(
        1049,
        3,
        3,
        OrderStatus.placed,
        {2: 3, 0: 1, 1: 2},
        discount: 15000,
        paid: 100000,
      ),
      at(1048, 1, 8, OrderStatus.delivered, {1: 10}, paid: 300000),
      at(1046, 4, 13, OrderStatus.delivered, {3: 6, 0: 2}),
      at(1045, 2, 15, OrderStatus.cancelled, {2: 2}, paid: 0),
      at(1041, 0, 19, OrderStatus.delivered, {1: 20, 2: 4}),
      at(1036, 5, 27, OrderStatus.delivered, {0: 5}),
    ];
  }

  List<StaffPayment> _seedPayments() {
    final farms = MockSeedData.farms;
    StaffPayment at(
      int i,
      int farm,
      int days,
      int amount,
      PaymentMethod method,
      PaymentStatus status, {
      String? reference,
      String by = 'Rahul Sharma',
      String? reason,
    }) {
      final farmer = farms[farm % farms.length].farmer;
      return StaffPayment(
        payment: FarmerPayment(
          id: 'payment-$i',
          amount: amount,
          status: status,
          method: method,
          at: _ago(days),
          reference: reference,
        ),
        farmerName: farmer.name,
        farmerMobile: farmer.mobile,
        writtenById: method == PaymentMethod.online ? null : 'exec-1',
        writtenBy: method == PaymentMethod.online ? null : by,
        rejectReason: reason,
      );
    }

    return [
      at(
        6,
        1,
        0,
        150000,
        PaymentMethod.bankDeposit,
        PaymentStatus.underReview,
        reference: '4367 1190 2281',
      ),
      at(5, 3, 1, 100000, PaymentMethod.other, PaymentStatus.underReview),
      at(
        4,
        4,
        6,
        500000,
        PaymentMethod.upi,
        PaymentStatus.paid,
        reference: '412209876541',
      ),
      at(
        3,
        1,
        7,
        300000,
        PaymentMethod.online,
        PaymentStatus.paid,
        reference: 'pay_Nv7Kq2',
      ),
      at(
        2,
        2,
        12,
        90000,
        PaymentMethod.upi,
        PaymentStatus.failed,
        reference: '412200000000',
        reason: 'This number is not in the bank statement',
      ),
    ];
  }

  static OrderItem _item(Product product, int count) => OrderItem(
        name: product.name,
        pack: product.pack,
        count: count,
        total: product.price * count,
      );

  @override
  Future<List<Product>> products() => _reply(() => [..._products]);

  @override
  Future<Product> addProduct(ProductDraft draft, {required String actionKey}) =>
      _reply(() {
        final product = Product.fromJson({...draft.toJson(), 'id': actionKey});
        _products.add(product);
        return product;
      });

  @override
  Future<void> changeProduct(String id, Map<String, dynamic> fields) =>
      _reply(() {
        final i = _products.indexWhere((p) => p.id == id);
        if (fields['is_deleted'] == true) {
          _gone[id] = _products.removeAt(i);
        } else if (fields['is_deleted'] == false) {
          _products.add(_gone.remove(id)!);
        } else {
          _products[i] = _products[i].withFields(fields);
        }
      });
  final _gone = <String, Product>{};

  @override
  Future<List<StaffOrder>> orders() => _reply(() => [..._orders]);

  @override
  Future<StaffOrder> placeOrder({
    required String farmId,
    required OrderDraft draft,
    required String actionKey,
  }) =>
      _reply(() {
        final farm = MockSeedData.farms.firstWhere((f) => f.id == farmId);
        final order = StaffOrder(
          bill: FarmerOrder(
            id: actionKey,
            number: 'SG-${1052 + _orders.length - 8}',
            placedAt: DateTime.now(),
            status: OrderStatus.placed,
            items: [
              for (final MapEntry(key: product, value: count)
                  in draft.counts.entries)
                _item(product, count),
            ],
            subtotal: draft.subtotal,
            discount: draft.discount,
            pointsUsed: draft.points,
            pointsValue: draft.pointsValue,
            total: draft.total,
            paid: 0,
          ),
          farmId: farm.id,
          farmName: farm.name,
          farmerName: farm.farmer.name,
          farmerMobile: farm.farmer.mobile,
          placedBy: farm.assignedExecutiveName,
        );
        _orders.insert(0, order);
        return order;
      });

  @override
  Future<void> setOrderStatus(String id, OrderStatus status) => _reply(() {
        final i = _orders.indexWhere((order) => order.id == id);
        _orders[i] = _orders[i].withStatus(status);
      });

  @override
  Future<List<StaffPayment>> payments() => _reply(() => [..._payments]);

  @override
  Future<void> recordPayment(
    String farmId, {
    required int amount,
    required PaymentMethod method,
    String? reference,
    String? proofUrl,
    required String actionKey,
  }) =>
      _reply(() {
        final farmer =
            MockSeedData.farms.firstWhere((f) => f.id == farmId).farmer;
        _payments.insert(
          0,
          StaffPayment(
            payment: FarmerPayment(
              id: actionKey,
              amount: amount,
              status: PaymentStatus.underReview,
              method: method,
              at: DateTime.now(),
              reference: reference,
            ),
            farmerName: farmer.name,
            farmerMobile: farmer.mobile,
            writtenById: 'me',
            writtenBy: 'Me',
            proofUrl: proofUrl,
          ),
        );
      });

  Future<void> _check(String id, {required bool good, String? reason}) =>
      _reply(() {
        final i = _payments.indexWhere((p) => p.id == id);
        _payments[i] = _payments[i].checked(good: good, reason: reason);
      });

  @override
  Future<void> approve(String paymentId) => _check(paymentId, good: true);

  @override
  Future<void> reject(String paymentId, String reason) =>
      _check(paymentId, good: false, reason: reason);

  @override
  Future<FarmerStanding> standing(String farmId) => _reply(
        () => FarmerStanding(
          toPay: _orders
              .where((order) => order.farmId == farmId)
              .fold(0, (sum, order) => sum + order.bill.due),
          points: 250,
          pointsValue: 25000,
        ),
      );

  @override
  Future<Buyback> buyback(String farmId) => _reply(
        () => _sales.putIfAbsent(
          farmId,
          () => Buyback.fromJson(MockFarmerSeed.buyback),
        ),
      );

  @override
  Future<void> recordSale(
    String farmId, {
    required DateTime day,
    required String crop,
    required double kg,
    required String actionKey,
  }) async {
    final old = await buyback(farmId);
    final amount = (kg * old.rate).round();
    _sales[farmId] = Buyback(
      rate: old.rate,
      soldKg: old.soldKg + kg,
      earned: old.earned + amount,
      paid: old.paid,
      payouts: old.payouts,
      sales: [
        BuybackSale(
          id: actionKey,
          soldOn: day,
          crop: crop,
          kg: kg,
          rate: old.rate,
          amount: amount,
          paid: false,
        ),
        ...old.sales,
      ],
    );
  }

  @override
  Future<void> payOut(
    String farmId, {
    required List<String> saleIds,
    required String reference,
    required String actionKey,
  }) async {
    final old = await buyback(farmId);
    _sales[farmId] = old.withPaid(
      saleIds.toSet(),
      BuybackPayout(
        id: actionKey,
        amount: old.sales
            .where((sale) => saleIds.contains(sale.id))
            .fold(0, (sum, sale) => sum + sale.amount),
        paidAt: DateTime.now(),
        reference: reference,
      ),
    );
  }

  @override
  Future<void> setBuybackRate(int paise) => _reply(() {});

  @override
  Future<void> addReport(
    String farmId, {
    required ReportKind kind,
    required DateTime day,
    String? note,
    required List<String> photoUrls,
    required String actionKey,
  }) =>
      _reply(() {});

  @override
  Future<void> addMedia({
    required bool isVideo,
    required String url,
    String? title,
    required String actionKey,
  }) =>
      _reply(() {});

  @override
  Future<void> removeMedia(String id) => _reply(() {});
}
