import '../../../core/config/app_config.dart';
import '../../models/enums.dart';
import '../../models/executive.dart';
import '../../models/farm.dart';
import '../contracts.dart';
import 'mock_seed_data.dart';

class MockExecutiveDataSource implements ExecutiveDataSource {
  MockExecutiveDataSource() : _executives = List.of(MockSeedData.executives);

  final List<Executive> _executives;

  @override
  Future<List<Executive>> list() async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    return List.unmodifiable(_executives);
  }

  @override
  Future<Executive> getById(String id) async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    return _executives.firstWhere(
      (e) => e.id == id,
      orElse: () => throw Exception('Executive not found'),
    );
  }

  @override
  Future<Executive> create(CreateExecutiveRequest request) async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    final nextNum = _executives
            .map((e) {
              final m = RegExp(r'^EXEC(\d+)$', caseSensitive: false)
                  .firstMatch(e.employeeId);
              return m == null ? 0 : int.tryParse(m.group(1)!) ?? 0;
            })
            .fold<int>(0, (a, b) => a > b ? a : b) +
        1;
    final exec = Executive(
      id: 'exec-${DateTime.now().millisecondsSinceEpoch}',
      employeeId: 'EXEC${nextNum.toString().padLeft(3, '0')}',
      name: request.name,
      mobile: request.mobile,
    );
    _executives.add(exec);
    return exec;
  }

  @override
  Future<void> setBlocked(String id, {required bool blocked}) async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    final index = _executives.indexWhere((e) => e.id == id);
    if (index < 0) throw Exception('Executive not found');
    _executives[index] = _executives[index].copyWith(
      status: blocked ? ExecutiveStatus.blocked : ExecutiveStatus.active,
    );
  }

  int get totalExecutives => _executives.length;
}

class MockFarmerDataSource implements FarmerDataSource {
  MockFarmerDataSource(this._farmDataSource);

  final FarmDataSource _farmDataSource;

  @override
  Future<List<FarmerWithFarms>> list() async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    final farms = await _farmDataSource.getFarms(const FarmFilter());
    final map = <String, FarmerWithFarms>{};
    for (final farm in farms) {
      final farmer = farm.farmer;
      if (map.containsKey(farmer.id)) {
        map[farmer.id] = FarmerWithFarms(
          farmer: farmer,
          farms: [...map[farmer.id]!.farms, farm],
        );
      } else {
        map[farmer.id] = FarmerWithFarms(farmer: farmer, farms: [farm]);
      }
    }
    return map.values.toList();
  }

  @override
  Future<FarmerWithFarms?> getById(String id) async {
    final all = await list();
    try {
      return all.firstWhere((f) => f.farmer.id == id);
    } catch (_) {
      return null;
    }
  }
}

class MockDashboardDataSource implements DashboardDataSource {
  MockDashboardDataSource({
    required this.farmCount,
    required this.executiveCount,
    required this.visitCount,
    required this.onboardedCount,
  });

  final int Function() farmCount;
  final int Function() executiveCount;
  final int Function() visitCount;
  final int Function() onboardedCount;

  @override
  Future<DashboardStats> getStats({DateTime? from, DateTime? to}) async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    if (from != null) {
      // Sample counts, so the graphs have a shape in mock mode.
      final n = from.day % 7 + from.month % 3;
      return DashboardStats(
        totalFarms: n ~/ 3,
        totalExecutives: executiveCount(),
        totalVisits: 2 + n * 2,
        farmersOnboarded: n ~/ 2,
        totalAcres: n * 4.5,
      );
    }

    return DashboardStats(
      totalFarms: farmCount(),
      totalExecutives: executiveCount(),
      totalVisits: visitCount(),
      farmersOnboarded: onboardedCount(),
      totalAcres: MockSeedData.farms.fold(0, (sum, f) => sum + f.totalAcres),
    );
  }

  @override
  Future<ExecutiveDashboard> getExecutiveDashboard() async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    final farms = MockSeedData.farms;
    return ExecutiveDashboard(
      greetingName: 'Rahul Sharma',
      dashboardDate: DateTime.now(),
      onboardedFarmsCount: farms.length,
      onboardedAcresTotal: farms.fold(0, (sum, f) => sum + f.totalAcres),
      onboardedFarms: [
        for (final f in farms)
          OnboardedFarmSummary(
            farmId: f.id,
            farmName: f.name,
            crop: f.crop,
            totalAcres: f.totalAcres,
            status: f.status.name,
            harvestDate: f.harvestDate,
          ),
      ],
      totalFarms: farms.length,
      visitedCount:
          farms.where((f) => f.status == FarmVisitStatus.visited).length,
      pendingCount: farms
          .where((f) =>
              f.status == FarmVisitStatus.pending ||
              f.status == FarmVisitStatus.ongoing)
          .length,
      harvestSoonCount: farms
          .where((f) => f.harvestDate
              .isBefore(DateTime.now().add(const Duration(days: 14))))
          .length,
    );
  }
}
