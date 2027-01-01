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
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 28;

  /// Radius for a shape sitting [padding] inside one with radius [outer].
  static double inner(double outer, double padding) =>
      (outer - padding).clamp(4, outer).toDouble();

  static const double touchTarget = 48;
  static const double buttonHeight = 56;
  static const double navBarHeight = 72;
}
