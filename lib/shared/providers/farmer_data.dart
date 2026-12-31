import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/dio_client.dart';
import '../../data/datasources/contracts.dart';
import '../../data/datasources/mock/mock_farmer_app_datasource.dart';
import '../../data/datasources/remote/api_farmer_app_datasource.dart';
import '../../data/models/farmer_app.dart';
import 'auth_provider.dart';
import 'farm_data.dart';

/// Everything the signed-in farmer sees. All of it opens from the phone first,
/// so it works with no signal.
final farmerAppProvider = Provider<FarmerAppDataSource>(
  (ref) => AppConfig.useMockData
      ? MockFarmerAppDataSource()
      : ApiFarmerAppDataSource(ref.watch(dioClientProvider)),
);

SavedProvider<T> _saved<T>(Future<T> Function(FarmerAppDataSource app) load) =>
    StateNotifierProvider(
      (ref) => savedNotifier(ref, (_) => load(ref.read(farmerAppProvider))),
    );

/// The farms, and who to call.
final farmerAccountProvider = _saved((app) => app.getAccount());
final farmerBalanceProvider = _saved((app) => app.getBalance());
final productsProvider = _saved((app) => app.listProducts());

/// Newest first.
final farmerOrdersProvider = _saved(
  (app) async => (await app.listOrders())
    ..sort((a, b) => b.placedAt.compareTo(a.placedAt)),
);

/// Newest first. Payment pages that were opened and left are not payments.
final farmerPaymentsProvider = _saved(
  (app) async => [
    for (final payment in await app.listPayments())
      if (payment.status != PaymentStatus.created) payment,
  ]..sort((a, b) => b.at.compareTo(a.at)),
);
final buybackProvider = _saved((app) => app.getBuyback());
final pointsProvider = _saved((app) => app.getPoints());

/// Latest first.
final farmReportsProvider = _saved(
  (app) async =>
      (await app.listReports())..sort((a, b) => b.takenOn.compareTo(a.takenOn)),
);

/// Latest first.
final mediaProvider = _saved(
  (app) async =>
      (await app.listMedia())..sort((a, b) => b.postedAt.compareTo(a.postedAt)),
);

/// Selected tab of the farmer's app (0 = Home, where everyone starts).
final farmerTabProvider = StateProvider<int>((ref) {
  ref.watch(currentUserProvider.select((user) => user?.id));
  return 0;
});
