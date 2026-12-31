import 'dart:ui';

import '../../../core/config/app_config.dart';
import '../../models/pickup.dart';
import '../contracts.dart';
import 'mock_farmer_seed.dart';
import 'mock_seed_data.dart';

/// Made-up pickups for mock mode: one for today, one on its way to the store,
/// and a season of paid ones behind them.
class MockProcurementDataSource implements ProcurementDataSource {
  late final List<Pickup> _pickups = _seed();
  final _rates = [
    const CropRate(
      crop: 'Jackfruit',
      paise: {CropGrade.a: 4000, CropGrade.b: 3200, CropGrade.c: 2400},
    ),
    const CropRate(
      crop: 'Turmeric',
      paise: {CropGrade.a: 2600, CropGrade.b: 2300, CropGrade.c: 1900},
    ),
    const CropRate(
      crop: 'Ginger',
      paise: {CropGrade.a: 6500, CropGrade.b: 5000, CropGrade.c: 3200},
    ),
  ];

  static const _signed = Signature([
    [
      Offset(0.1, 0.6),
      Offset(0.16, 0.3),
      Offset(0.22, 0.65),
      Offset(0.28, 0.35),
      Offset(0.34, 0.6),
      Offset(0.42, 0.45),
      Offset(0.5, 0.6),
      Offset(0.6, 0.4),
      Offset(0.7, 0.58),
      Offset(0.86, 0.42),
    ],
  ]);

  static DateTime _day(int from) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + from, 10);
  }

  static Weighing _weighed(
    int day,
    List<double> crates,
    CropGrade grade,
    int rate, {
    double cut = 0,
    CutReason? reason,
  }) =>
      Weighing(
        crates: [for (final kg in crates) Crate(gross: kg, tare: 1.5)],
        grade: grade,
        rate: rate,
        cut: cut,
        cutReason: reason,
        signature: _signed,
        at: _day(day),
      );

  static List<Pickup> _seed() {
    final farms = MockSeedData.farms;
    Pickup at(
      int number,
      int farm,
      int day,
      PickupStage stage, {
      double expected = 300,
      Weighing? weighing,
      String? reference,
      String? reason,
    }) {
      final from = farms[farm % farms.length];
      return Pickup(
        id: 'pickup-$number',
        number: 'P-$number',
        farmId: from.id,
        farmName: from.name,
        farmerName: from.farmer.name,
        farmerMobile: from.farmer.mobile,
        place: from.location,
        crop: from.crop,
        day: _day(day),
        expectedKg: expected,
        executiveName: from.assignedExecutiveName,
        stage: stage,
        weighing: weighing,
        receivedKg: stage == PickupStage.received || stage == PickupStage.paid
            ? weighing?.netKg
            : null,
        receivedAt: stage == PickupStage.received || stage == PickupStage.paid
            ? _day(day)
            : null,
        paidAt: stage == PickupStage.paid ? _day(day + 2) : null,
        reference: reference,
        cancelReason: reason,
      );
    }

    return [
      at(1048, 0, 0, PickupStage.planned, expected: 420),
      at(1047, 2, 1, PickupStage.planned, expected: 260),
      at(1046, 3, 5, PickupStage.planned, expected: 610),
      at(
        1045,
        1,
        -1,
        PickupStage.weighed,
        expected: 180,
        weighing: _weighed(
          -1,
          [26.5, 27, 25.8, 26.2, 24.9, 27.4, 18.2],
          CropGrade.b,
          3200,
          cut: 4,
          reason: CutReason.wet,
        ),
      ),
      at(
        1044,
        0,
        -4,
        PickupStage.received,
        weighing: _weighed(-4, List.filled(12, 26.4), CropGrade.a, 4000),
      ),
      at(
        1043,
        4,
        -9,
        PickupStage.paid,
        weighing: _weighed(-9, List.filled(18, 25.7), CropGrade.a, 4000),
        reference: 'NEFT 88213004',
      ),
      at(
        1042,
        2,
        -16,
        PickupStage.paid,
        weighing: _weighed(
          -16,
          List.filled(9, 27.1),
          CropGrade.c,
          2400,
          cut: 8,
          reason: CutReason.damaged,
        ),
        reference: 'UPI 520118834',
      ),
      at(1041, 5, -20, PickupStage.cancelled, reason: 'Rain on the road'),
    ];
  }

  int _at(String id) => _pickups.indexWhere((pickup) => pickup.id == id);

  Future<void> _change(String id, Pickup Function(Pickup pickup) to) async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    final i = _at(id);
    if (i >= 0) _pickups[i] = to(_pickups[i]);
  }

  @override
  Future<List<Pickup>> list() async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    return [..._pickups];
  }

  @override
  Future<List<Pickup>> listForFarmer() async => [
        for (final pickup in _pickups)
          if (const ['P-1048', 'P-1044', 'P-1043'].contains(pickup.number))
            Pickup(
              id: pickup.id,
              number: pickup.number,
              farmId: 'farm-n1',
              farmName: 'Canal side farm',
              farmerName: MockFarmerSeed.user.name,
              farmerMobile: MockFarmerSeed.user.mobile ?? '',
              place: 'Kadiri, Sri Sathya Sai',
              crop: 'Jackfruit',
              day: pickup.day,
              expectedKg: pickup.expectedKg,
              executiveName: 'Rahul Sharma',
              stage: pickup.stage,
              weighing: pickup.weighing,
              receivedKg: pickup.receivedKg,
              receivedAt: pickup.receivedAt,
              paidAt: pickup.paidAt,
              reference: pickup.reference,
            ),
      ];

  @override
  Future<List<CropRate>> rates() async => [..._rates];

  @override
  Future<Pickup> plan({
    required String farmId,
    required String crop,
    required DateTime day,
    required double expectedKg,
    String note = '',
    required String actionKey,
  }) async {
    await Future<void>.delayed(AppConfig.mockNetworkDelay);
    final known = _pickups.indexWhere((pickup) => pickup.id == actionKey);
    if (known >= 0) return _pickups[known];
    final farm = MockSeedData.farms.firstWhere((farm) => farm.id == farmId);
    final pickup = Pickup(
      id: actionKey,
      number: 'P-${1049 + _pickups.length - 8}',
      farmId: farmId,
      farmName: farm.name,
      farmerName: farm.farmer.name,
      farmerMobile: farm.farmer.mobile,
      place: farm.location,
      crop: crop,
      day: day,
      expectedKg: expectedKg,
      note: note,
    );
    _pickups.insert(0, pickup);
    return pickup;
  }

  @override
  Future<void> weigh(
    String id,
    Weighing weighing, {
    required String actionKey,
  }) =>
      _change(
        id,
        (p) => p.copyWith(stage: PickupStage.weighed, weighing: weighing),
      );

  @override
  Future<void> receive(String id, double kg) => _change(
        id,
        (p) => p.copyWith(
          stage: PickupStage.received,
          receivedKg: kg,
          receivedAt: DateTime.now(),
        ),
      );

  @override
  Future<void> cancel(String id, String reason) => _change(
        id,
        (p) => p.copyWith(stage: PickupStage.cancelled, cancelReason: reason),
      );

  @override
  Future<void> pay(
    String id,
    String reference, {
    required String actionKey,
  }) =>
      _change(
        id,
        (p) => p.copyWith(
          stage: PickupStage.paid,
          reference: reference,
          paidAt: DateTime.now(),
        ),
      );

  @override
  Future<void> setRate(CropRate rate) async {
    final i = _rates.indexWhere((known) => known.crop == rate.crop);
    if (i < 0) {
      _rates.add(rate);
    } else {
      _rates[i] = rate;
    }
  }
}
