import '../../models/enums.dart';
import '../../models/interaction.dart';
import '../contracts.dart';

/// In-memory mock used only when [AppConfig.useMockData] is true.
class MockInteractionDataSource implements InteractionDataSource {
  MockInteractionDataSource({String? Function()? userId})
      : _userId = userId ?? (() => 'exec-1');

  final String? Function() _userId;

  static FarmerInteraction _lead(
    int n,
    String name,
    String place,
    double acres,
    String crop,
    InteractionTimeline timeline,
    InteractionStatus status, {
    String by = 'exec-1',
    String? notes,
  }) {
    final at = DateTime.now().subtract(Duration(days: n * 3));
    return FarmerInteraction(
      id: 'lead-$n',
      executiveId: by,
      farmerName: name,
      phoneNumber: '+91 90000 1000$n',
      landLocation: place,
      acres: acres,
      currentCrop: crop,
      plannedTimeline: timeline,
      status: status,
      notes: notes,
      createdAt: at,
      updatedAt: at,
    );
  }

  final List<FarmerInteraction> _items = [
    _lead(
      0,
      'Lakshmi Devi',
      'Kondapur, Sangareddy',
      4,
      'Cotton',
      InteractionTimeline.twoWeeks,
      InteractionStatus.readyToOnboard,
      notes: 'Wants to see a neighbouring farm first.',
    ),
    _lead(
      1,
      'Venkata Subrahmanya Narasimha Raju',
      'Chinna Shankarampet, Medak',
      12.5,
      'Dragon fruit',
      InteractionTimeline.twoMonths,
      InteractionStatus.takingTime,
    ),
    _lead(
      2,
      'Manjunath Gowda',
      'Hosakote',
      2.25,
      'Millets',
      InteractionTimeline.fourPlusMonths,
      InteractionStatus.uncertain,
    ),
    _lead(
      3,
      'Savitri Bai',
      'Zaheerabad, Sangareddy',
      6,
      'Turmeric',
      InteractionTimeline.oneWeek,
      InteractionStatus.readyToOnboard,
      by: 'exec-2',
    ),
    _lead(
      4,
      'Basavaraj Patil',
      'Humnabad, Bidar',
      9,
      'Maize',
      InteractionTimeline.twoMonths,
      InteractionStatus.takingTime,
      by: 'exec-2',
      notes: 'Call after the maize is sold.',
    ),
  ];

  @override
  Future<List<FarmerInteraction>> listAll() async => [..._items]
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<FarmerInteraction>> listMine({
    String? search,
    InteractionStatus? status,
  }) async {
    var items = _items.where((e) => e.executiveId == _userId()).toList();
    if (status != null) {
      items = items.where((e) => e.status == status).toList();
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      items = items
          .where(
            (e) =>
                e.farmerName.toLowerCase().contains(q) ||
                e.phoneNumber.contains(q) ||
                e.landLocation.toLowerCase().contains(q),
          )
          .toList();
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  @override
  Future<FarmerInteraction> create(
    CreateInteractionRequest request, {
    String? actionKey,
  }) async {
    final now = DateTime.now();
    final item = FarmerInteraction(
      id: 'mock-${now.millisecondsSinceEpoch}',
      executiveId: _userId() ?? '',
      farmerName: request.farmerName,
      phoneNumber: request.phoneNumber,
      landLocation: request.landLocation,
      acres: request.acres,
      currentCrop: request.currentCrop,
      plannedTimeline: request.plannedTimeline,
      status: request.status,
      notes: request.notes,
      createdAt: now,
      updatedAt: now,
    );
    _items.insert(0, item);
    return item;
  }

  @override
  Future<FarmerInteraction> update(
    String id,
    UpdateInteractionRequest request,
  ) async {
    final index = _items.indexWhere((e) => e.id == id);
    if (index < 0) {
      throw StateError('Interaction not found');
    }
    final current = _items[index];
    final updated = FarmerInteraction(
      id: current.id,
      executiveId: current.executiveId,
      farmerName: request.farmerName ?? current.farmerName,
      phoneNumber: request.phoneNumber ?? current.phoneNumber,
      landLocation: request.landLocation ?? current.landLocation,
      acres: request.acres ?? current.acres,
      currentCrop: request.currentCrop ?? current.currentCrop,
      plannedTimeline: request.plannedTimeline ?? current.plannedTimeline,
      status: request.status ?? current.status,
      notes: request.notes ?? current.notes,
      createdAt: current.createdAt,
      updatedAt: DateTime.now(),
    );
    _items[index] = updated;
    return updated;
  }

  @override
  Future<FarmerInteraction?> getById(String id) async {
    try {
      return _items.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }
}
