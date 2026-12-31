import '../datasources/contracts.dart';
import '../models/executive.dart';

class ExecutiveRepository {
  ExecutiveRepository(this._dataSource);

  final ExecutiveDataSource _dataSource;

  Future<List<Executive>> list() => _dataSource.list();

  Future<Executive> getById(String id) => _dataSource.getById(id);

  Future<Executive> create(CreateExecutiveRequest request) =>
      _dataSource.create(request);

  /// A blocked executive is signed out and cannot sign in again.
  Future<void> setBlocked(String id, {required bool blocked}) =>
      _dataSource.setBlocked(id, blocked: blocked);
}
