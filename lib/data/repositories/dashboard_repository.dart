import '../datasources/contracts.dart';
import '../models/executive.dart';

class DashboardRepository {
  DashboardRepository(this._dataSource);

  final DashboardDataSource _dataSource;

  Future<DashboardStats> getStats({DateTime? from, DateTime? to}) =>
      _dataSource.getStats(from: from, to: to);

  Future<ExecutiveDashboard> getExecutiveDashboard() =>
      _dataSource.getExecutiveDashboard();
}
