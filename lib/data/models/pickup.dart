import 'dart:ui';

/// Where a pickup is on its way from the farm to the farmer's money.
enum PickupStage {
  planned,
  weighed,

  /// At the Shine Gold store.
  received,
  paid,
  cancelled;

  static PickupStage of(Object? name) =>
      values.asNameMap()['$name'] ?? PickupStage.planned;
}

enum CropGrade {
  a,
  b,
  c;

  String get letter => name.toUpperCase();

  static CropGrade? of(Object? letter) =>
      values.asNameMap()['$letter'.toLowerCase()];
}

/// Why some of the weight is not paid for.
enum CutReason {
  wet,
  damaged,
  dirt,
  unripe;

  static CutReason? of(Object? name) => values.asNameMap()['$name'];
}

/// One crate on the scale: with the crop in it, and empty.
class Crate {
  const Crate({required this.gross, required this.tare});

  factory Crate.fromJson(Map<String, dynamic> json) => Crate(
        gross: _double(json['gross_kg']),
        tare: _double(json['tare_kg']),
      );

  final double gross;
  final double tare;

  double get net => gross - tare;

  Map<String, dynamic> toJson() => {'gross_kg': gross, 'tare_kg': tare};
}

/// What the farmer drew with a finger, each point as a share of the box, so it
/// can be drawn again at any size.
class Signature {
  const Signature(this.strokes);

  static Signature? fromJson(Object? json) {
    if (json is! List || json.isEmpty) return null;
    return Signature([
      for (final stroke in json)
        if (stroke is List)
          [
            for (final point in stroke)
              if (point is List && point.length == 2)
                Offset(_double(point[0]), _double(point[1])),
          ],
    ]);
  }

  final List<List<Offset>> strokes;

  /// A dot is not a name.
  bool get isEnough =>
      strokes.fold(0, (points, stroke) => points + stroke.length) > 8;

  List<Object> toJson() => [
        for (final stroke in strokes)
          [
            for (final point in stroke) [_short(point.dx), _short(point.dy)],
          ],
      ];

  static double _short(double x) => (x * 1000).round() / 1000;
}

/// Everything settled at the farm: what it weighed, how good it was, and the
/// farmer's yes.
class Weighing {
  const Weighing({
    required this.crates,
    required this.grade,
    required this.rate,
    this.cut = 0,
    this.cutReason,
    this.signature,
    required this.at,
  });

  factory Weighing.fromJson(Map<String, dynamic> json) => Weighing(
        crates: [
          for (final crate in json['crates'] as List? ?? const [])
            Crate.fromJson(Map<String, dynamic>.from(crate as Map)),
        ],
        grade: CropGrade.of(json['grade']) ?? CropGrade.a,
        rate: _int(json['rate_per_kg_paise']),
        cut: _double(json['cut_percent']),
        cutReason: CutReason.of(json['cut_reason']),
        signature: Signature.fromJson(json['signature']),
        at: _moment(json['weighed_at']) ?? DateTime.now(),
      );

  final List<Crate> crates;
  final CropGrade grade;

  /// Paise for each kg of this [grade].
  final int rate;

  /// Percent of the weight that is not paid for.
  final double cut;
  final CutReason? cutReason;
  final Signature? signature;
  final DateTime at;

  double get netKg => netOf(crates);
  double get paidKg => netKg * (1 - cut / 100);
  double get cutKg => netKg - paidKg;

  /// To whole rupees, half up, as it is paid out.
  int get amount => (paidKg * rate / 100).round() * 100;

  /// In tenths of a gram, so forty crates of 25.1 kg do not end in a long
  /// fraction.
  static double netOf(List<Crate> crates) =>
      (crates.fold<double>(0, (kg, crate) => kg + crate.net) * 1000).round() /
      1000;

  Map<String, dynamic> toJson() => {
        'crates': [for (final crate in crates) crate.toJson()],
        'grade': grade.letter,
        'rate_per_kg_paise': rate,
        'cut_percent': cut,
        if (cut > 0 && cutReason != null) 'cut_reason': cutReason!.name,
        if (signature != null) 'signature': signature!.toJson(),
        'weighed_at': at.toUtc().toIso8601String(),
      };
}

/// One load of a crop that Shine Gold buys from a farm.
class Pickup {
  const Pickup({
    required this.id,
    this.number = '',
    required this.farmId,
    required this.farmName,
    required this.farmerName,
    this.farmerMobile = '',
    this.place = '',
    required this.crop,
    required this.day,
    this.expectedKg = 0,
    this.note = '',
    this.executiveName = '',
    this.stage = PickupStage.planned,
    this.weighing,
    this.serverAmount,
    this.receivedKg,
    this.receivedAt,
    this.paidAt,
    this.reference,
    this.cancelReason,
    this.isUnsent = false,
    this.refused,
  });

  factory Pickup.fromJson(Map<String, dynamic> json) {
    final weighing = json['weighing'];
    return Pickup(
      id: '${json['id']}',
      number: _text(json['number']),
      farmId: '${json['farm_id'] ?? ''}',
      farmName: _text(json['farm_name']),
      farmerName: _text(json['farmer_name']),
      farmerMobile: _text(json['farmer_mobile_number']),
      place: _text(json['place']),
      crop: _text(json['crop']),
      day: DateTime.tryParse('${json['pickup_date']}') ?? DateTime.now(),
      expectedKg: _double(json['expected_kg']),
      note: _text(json['note']),
      executiveName: _text(json['executive_name']),
      stage: PickupStage.of(json['status']),
      weighing: weighing is Map
          ? Weighing.fromJson(Map<String, dynamic>.from(weighing))
          : null,
      serverAmount:
          json['amount_paise'] == null ? null : _int(json['amount_paise']),
      receivedKg:
          json['received_kg'] == null ? null : _double(json['received_kg']),
      receivedAt: _moment(json['received_at']),
      paidAt: _moment(json['paid_at']),
      reference: json['reference'] as String?,
      cancelReason: json['cancel_reason'] as String?,
    );
  }

  final String id;

  /// What people say on the phone: `P-1042`.
  final String number;
  final String farmId;
  final String farmName;
  final String farmerName;
  final String farmerMobile;
  final String place;
  final String crop;
  final DateTime day;
  final double expectedKg;
  final String note;
  final String executiveName;
  final PickupStage stage;
  final Weighing? weighing;

  /// The server has the last word on money.
  final int? serverAmount;
  final double? receivedKg;
  final DateTime? receivedAt;
  final DateTime? paidAt;
  final String? reference;
  final String? cancelReason;

  /// Weighed on this phone, and still to be sent.
  final bool isUnsent;

  /// Weighed on this phone, but the server said no, and why.
  final (Weighing, String)? refused;

  /// What it weighs as far as anybody knows yet.
  double get kg => weighing?.netKg ?? expectedKg;
  int get amount => serverAmount ?? weighing?.amount ?? 0;
  bool get isOwed =>
      stage == PickupStage.weighed || stage == PickupStage.received;

  Pickup copyWith({
    PickupStage? stage,
    Weighing? weighing,
    double? receivedKg,
    DateTime? receivedAt,
    DateTime? paidAt,
    String? reference,
    String? cancelReason,
    bool? isUnsent,
    (Weighing, String)? refused,
  }) =>
      Pickup(
        id: id,
        number: number,
        farmId: farmId,
        farmName: farmName,
        farmerName: farmerName,
        farmerMobile: farmerMobile,
        place: place,
        crop: crop,
        day: day,
        expectedKg: expectedKg,
        note: note,
        executiveName: executiveName,
        stage: stage ?? this.stage,
        weighing: weighing ?? this.weighing,
        serverAmount: weighing == null ? serverAmount : null,
        receivedKg: receivedKg ?? this.receivedKg,
        receivedAt: receivedAt ?? this.receivedAt,
        paidAt: paidAt ?? this.paidAt,
        reference: reference ?? this.reference,
        cancelReason: cancelReason ?? this.cancelReason,
        isUnsent: isUnsent ?? this.isUnsent,
        refused: refused,
      );
}

/// What Shine Gold pays for a kg of one crop, by how good it is.
class CropRate {
  const CropRate({required this.crop, required this.paise});

  factory CropRate.fromJson(Map<String, dynamic> json) => CropRate(
        crop: _text(json['crop']),
        paise: {
          for (final grade in CropGrade.values)
            grade: _int(json['grade_${grade.name}_paise']),
        },
      );

  final String crop;

  /// Zero where the office has not set one.
  final Map<CropGrade, int> paise;

  int of(CropGrade grade) => paise[grade] ?? 0;

  Map<String, dynamic> toJson() => {
        'crop': crop,
        for (final grade in CropGrade.values)
          'grade_${grade.name}_paise': of(grade),
      };
}

double _double(Object? value) => value is num ? value.toDouble() : 0;
int _int(Object? value) => value is num ? value.round() : 0;
String _text(Object? value) => value is String ? value.trim() : '';
DateTime? _moment(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;
