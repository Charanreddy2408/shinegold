import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/dio_client.dart';
import '../../data/datasources/contracts.dart';
import '../../data/datasources/mock/mock_store_datasource.dart';
import '../../data/datasources/remote/api_money_datasource.dart';
import '../../data/datasources/remote/api_post_datasource.dart';
import '../../data/datasources/remote/api_store_datasource.dart';
import '../../data/models/farmer_app.dart';
import '../../data/models/store.dart';
import 'farm_data.dart';
import 'farmer_data.dart';
import 'saved_data.dart';

final _mockStoreProvider = Provider((_) => MockStoreDataSource());

final storeSourceProvider = Provider<StoreDataSource>(
  (ref) => AppConfig.useMockData
      ? ref.watch(_mockStoreProvider)
      : ApiStoreDataSource(ref.watch(dioClientProvider)),
);
final moneySourceProvider = Provider<MoneyDataSource>(
  (ref) => AppConfig.useMockData
      ? ref.watch(_mockStoreProvider)
      : ApiMoneyDataSource(ref.watch(dioClientProvider)),
);
final postSourceProvider = Provider<PostDataSource>(
  (ref) => AppConfig.useMockData
      ? ref.watch(_mockStoreProvider)
      : ApiPostDataSource(ref.watch(dioClientProvider)),
);

/// What is in the shop, by name.
final SavedProvider<List<Product>> staffProductsProvider =
    StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) async => (await ref.read(storeSourceProvider).products())
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
  ),
);

/// Every order this person looks after, newest first.
final SavedProvider<List<StaffOrder>> staffOrdersProvider =
    StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) async => (await ref.read(storeSourceProvider).orders())
      ..sort((a, b) => b.bill.placedAt.compareTo(a.bill.placedAt)),
  ),
);

/// Money that came in, newest first. Pages that were opened and never paid are
/// not payments. For the office only.
final SavedProvider<List<StaffPayment>> staffPaymentsProvider =
    StateNotifierProvider(
  (ref) => savedNotifier(
    ref,
    (_) async => [
      for (final payment in await ref.read(moneySourceProvider).payments())
        if (payment.payment.status != PaymentStatus.created) payment,
    ]..sort((a, b) => b.payment.at.compareTo(a.payment.at)),
  ),
);

typedef _ByFarm<T>
    = StateNotifierProviderFamily<SavedNotifier<T>, Saved<T>, String>;

/// What the farmer of one farm still owes, and their points.
final _ByFarm<FarmerStanding> standingProvider = StateNotifierProvider.family(
  (ref, farmId) => savedNotifier(
    ref,
    (_) => ref.read(moneySourceProvider).standing(farmId),
  ),
);

/// What the farmer of one farm sold to Shine Gold.
final _ByFarm<Buyback> farmBuybackProvider = StateNotifierProvider.family(
  (ref, farmId) => savedNotifier(
    ref,
    (_) => ref.read(moneySourceProvider).buyback(farmId),
  ),
);

final storeProvider = Provider<Store>(Store.new);

/// What staff do in the shop and with money. Changes show at once and are put
/// back if the server says no.
class Store {
  Store(this._ref);

  final Ref _ref;

  StoreDataSource get _shop => _ref.read(storeSourceProvider);
  MoneyDataSource get _money => _ref.read(moneySourceProvider);
  PostDataSource get _post => _ref.read(postSourceProvider);

  Future<StaffOrder> placeOrder(
    String farmId,
    OrderDraft draft,
    String actionKey,
  ) async {
    final order = await _shop.placeOrder(
      farmId: farmId,
      draft: draft,
      actionKey: actionKey,
    );
    await _ref.read(staffOrdersProvider.notifier).refresh();
    _stale(farmId);
    return order;
  }

  Future<void> setStatus(StaffOrder order, OrderStatus status) async {
    await _ref.read(staffOrdersProvider.notifier).change(
          apply: (orders) => [
            for (final one in orders)
              one.id == order.id ? one.withStatus(status) : one,
          ],
          send: () => _shop.setOrderStatus(order.id, status),
        );
    _stale(order.farmId);
  }

  /// Adds it, or changes the one with [id].
  Future<void> saveProduct(
    ProductDraft draft, {
    String? id,
    required String actionKey,
  }) async {
    if (id == null) {
      await _shop.addProduct(draft, actionKey: actionKey);
    } else {
      await _shop.changeProduct(id, draft.toJson());
    }
    await _ref.read(staffProductsProvider.notifier).refresh();
  }

  Future<void> setAvailable(Product product, bool available) =>
      _ref.read(staffProductsProvider.notifier).change(
            apply: (products) => [
              for (final one in products)
                one.id == product.id
                    ? one.withFields({'is_available': available})
                    : one,
            ],
            send: () =>
                _shop.changeProduct(product.id, {'is_available': available}),
          );

  /// Out of the shop, or back in. Old bills keep it either way.
  Future<void> setInShop(Product product, {required bool inShop}) =>
      _ref.read(staffProductsProvider.notifier).change(
            apply: (products) => [
              for (final one in products)
                if (one.id != product.id) one,
              if (inShop) product,
            ]..sort((a, b) => a.name.compareTo(b.name)),
            send: () =>
                _shop.changeProduct(product.id, {'is_deleted': !inShop}),
          );

  Future<void> recordPayment(
    String farmId, {
    required int amount,
    required PaymentMethod method,
    String? reference,
    String? proofUrl,
    required String actionKey,
  }) async {
    await _money.recordPayment(
      farmId,
      amount: amount,
      method: method,
      reference: reference,
      proofUrl: proofUrl,
      actionKey: actionKey,
    );
    _stale(farmId);
    final payments = _ref.read(staffPaymentsProvider.notifier);
    if (payments.hasStarted) await payments.refresh();
  }

  /// Says whether the money of [payment] has arrived.
  Future<void> check(
    StaffPayment payment, {
    required bool good,
    String? reason,
  }) async {
    await _ref.read(staffPaymentsProvider.notifier).change(
          apply: (payments) => [
            for (final one in payments)
              one.id == payment.id
                  ? one.checked(good: good, reason: reason)
                  : one,
          ],
          send: () => good
              ? _money.approve(payment.id)
              : _money.reject(payment.id, reason ?? ''),
        );
    // Paid money is spread over the bills.
    final orders = _ref.read(staffOrdersProvider.notifier);
    if (good && orders.hasStarted) await orders.refresh();
  }

  Future<void> recordSale(
    String farmId, {
    required DateTime day,
    required String crop,
    required double kg,
    required String actionKey,
  }) async {
    await _money.recordSale(
      farmId,
      day: day,
      crop: crop,
      kg: kg,
      actionKey: actionKey,
    );
    await _ref.read(farmBuybackProvider(farmId).notifier).refresh();
  }

  Future<void> payOut(
    String farmId, {
    required List<BuybackSale> sales,
    required String reference,
    required String actionKey,
  }) =>
      _ref.read(farmBuybackProvider(farmId).notifier).change(
            apply: (buyback) => buyback.withPaid(
              {for (final sale in sales) sale.id},
              BuybackPayout(
                id: actionKey,
                amount: sales.fold(0, (sum, sale) => sum + sale.amount),
                paidAt: DateTime.now(),
                reference: reference,
              ),
            ),
            send: () => _money.payOut(
              farmId,
              saleIds: [for (final sale in sales) sale.id],
              reference: reference,
              actionKey: actionKey,
            ),
          );

  Future<void> setBuybackRate(int paise, {required String farmId}) async {
    await _money.setBuybackRate(paise);
    await _ref.read(farmBuybackProvider(farmId).notifier).refresh();
  }

  Future<void> addReport(
    String farmId, {
    required ReportKind kind,
    required DateTime day,
    String? note,
    required List<String> photoUrls,
    required String actionKey,
  }) =>
      _post.addReport(
        farmId,
        kind: kind,
        day: day,
        note: note,
        photoUrls: photoUrls,
        actionKey: actionKey,
      );

  Future<void> addMedia({
    required bool isVideo,
    required String url,
    String? title,
    required String actionKey,
  }) async {
    await _post.addMedia(
      isVideo: isVideo,
      url: url,
      title: title,
      actionKey: actionKey,
    );
    await _ref.read(mediaProvider.notifier).refresh();
  }

  Future<void> removeMedia(MediaItem item) =>
      _ref.read(mediaProvider.notifier).change(
            apply: (items) => [
              for (final one in items)
                if (one.id != item.id) one,
            ],
            send: () => _post.removeMedia(item.id),
          );

  /// What this farm's farmer owes is different now. Looked up again when it is
  /// next shown.
  void _stale(String farmId) => _ref.invalidate(standingProvider(farmId));
}
