import '../../../data/models/pickup.dart';

/// What has been filled in on the weighing page so far. Anything that changes
/// the price takes the signature away: a farmer signs what they have seen.
class WeighAnswers {
  final List<Crate> crates = [];

  /// The empty crate, kept from one crate to the next: they are all alike.
  double tare = 1.5;

  /// On the scale but not on the truck yet: typed, and not added.
  double typed = 0;
  CropGrade? grade;
  double cut = 0;
  CutReason? reason;
  Signature? signature;

  static const double mostCut = 30;

  double get netKg => Weighing.netOf(crates);

  void addCrate(double gross) {
    crates.add(Crate(gross: gross, tare: tare));
    typed = 0;
    signature = null;
  }

  /// Going on with a crate still on the scale counts it too.
  void addTyped() {
    if (typed > tare) addCrate(typed);
  }

  Crate removeCrate(int index) {
    signature = null;
    return crates.removeAt(index);
  }

  void insertCrate(int index, Crate crate) {
    signature = null;
    crates.insert(index.clamp(0, crates.length), crate);
  }

  void choose(CropGrade chosen) {
    if (grade != chosen) signature = null;
    grade = chosen;
  }

  void setCut(double percent) {
    cut = percent.clamp(0, mostCut).toDouble();
    if (cut == 0) reason = null;
    signature = null;
  }

  void because(CutReason why) {
    if (reason != why) signature = null;
    reason = why;
  }

  Weighing toWeighing({required int rate, required DateTime at}) => Weighing(
        crates: List.unmodifiable(crates),
        grade: grade!,
        rate: rate,
        cut: cut,
        cutReason: reason,
        signature: signature,
        at: at,
      );

  /// For the draft. The signature is not kept: it is asked for at the end.
  Map<String, dynamic> toJson() => crates.isEmpty
      ? {}
      : {
          'crates': [for (final crate in crates) crate.toJson()],
          'tare': tare,
          if (grade != null) 'grade': grade!.letter,
          'cut': cut,
          if (reason != null) 'reason': reason!.name,
        };

  /// The crates and answers of [weighing], to be looked at again.
  void take(Weighing weighing) {
    fill({
      'crates': [for (final crate in weighing.crates) crate.toJson()],
      'tare': weighing.crates.lastOrNull?.tare,
      'grade': weighing.grade.letter,
      'cut': weighing.cut,
      'reason': weighing.cutReason?.name,
    });
  }

  void fill(Map<String, dynamic> json) {
    crates
      ..clear()
      ..addAll([
        for (final crate in json['crates'] as List? ?? const [])
          Crate.fromJson(Map<String, dynamic>.from(crate as Map)),
      ]);
    tare = (json['tare'] as num?)?.toDouble() ?? 1.5;
    grade = CropGrade.of(json['grade']);
    cut = (json['cut'] as num?)?.toDouble() ?? 0;
    reason = CutReason.of(json['reason']);
    signature = null;
  }
}
