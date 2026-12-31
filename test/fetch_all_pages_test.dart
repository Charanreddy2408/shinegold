import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/network/json_helpers.dart';

void main() {
  Future<PaginatedResult<int>> Function(int) pagesOf(
    List<int> all,
    int pageSize,
    List<int> requested,
  ) =>
      (page) async {
        requested.add(page);
        return PaginatedResult(
          items: all.skip((page - 1) * pageSize).take(pageSize).toList(),
          total: all.length,
          page: page,
          pageSize: pageSize,
        );
      };

  test('loads every page in order', () async {
    final requested = <int>[];
    final all = List.generate(72, (i) => i);
    final items = await fetchAllPages(
      pagesOf(all, 50, requested),
      idOf: (i) => '$i',
    );
    expect(items, all);
    expect(requested, [1, 2]);
  });

  test('stops after one request when everything fits', () async {
    final requested = <int>[];
    await fetchAllPages(pagesOf([1, 2], 2, requested), idOf: (i) => '$i');
    expect(requested, [1]);
  });

  test('handles an empty list and drops repeats', () async {
    expect(await fetchAllPages(pagesOf([], 50, []), idOf: (i) => '$i'), isEmpty);
    expect(
      await fetchAllPages(pagesOf([1, 2, 2, 3], 2, []), idOf: (i) => '$i'),
      [1, 2, 3],
    );
  });

  test('does not loop forever if the total is wrong', () async {
    final items = await fetchAllPages<int>(
      (page) async => PaginatedResult(
        items: page == 1 ? [1] : [],
        total: 99,
        page: page,
        pageSize: 1,
      ),
      idOf: (i) => '$i',
    );
    expect(items, [1]);
  });
}
