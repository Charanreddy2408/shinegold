import 'dart:math' as math;

/// The 8 point scale. [sm] inside a group, [lg] between things, [xxl] between
/// sections, [xxxl] around the one thing a page is about. [xs] is the half step,
/// for two lines that belong together and for an icon next to its word.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double lg = 16;
  static const double xxl = 24;
  static const double xxxl = 32;

  // Corners: small tile, control, card, sheet. For something nested use
  // [inner], never a new number.
  static const double radiusSm = 8;
  static const double radiusMd = 16;
  static const double radiusLg = 24;
  static const double radiusXl = 32;

  /// Radius for a shape standing [gap] inside one with radius [outer], so both
  /// corners turn round the same point and the gap is even all the way.
  ///
  /// [gap] runs from the outside edge of the one to the edge of the other: the
  /// padding, and the border where that takes up room. Never under half of
  /// [outer]. Further apart the two no longer read as a pair, so it eases back
  /// to the shape's [own] radius, and is there at twice [outer].
  static double inner(double outer, double gap, {double? own}) {
    final half = outer / 2;
    final fitting = math.max(outer - gap, half);
    if (own == null) return fitting;
    final apart = ((gap - half) / (2 * outer - half)).clamp(0.0, 1.0);
    return fitting + (own - fitting) * apart;
  }

  static const double touchTarget = 48;
  static const double buttonHeight = 56;
  static const double navBarHeight = 72;
}
