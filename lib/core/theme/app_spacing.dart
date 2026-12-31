/// Spacing steps by 4. Within a group use [sm] or [md]; between groups use at
/// least twice that.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  // Corners: small tile, control, card, sheet. For something nested use
  // [inner], never a new number.
  static const double radiusSm = 8;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 28;
  static const double radiusHeader = 28;

  /// Radius for a shape sitting [padding] inside one with radius [outer].
  static double inner(double outer, double padding) =>
      (outer - padding).clamp(4, outer).toDouble();

  static const double touchTarget = 48;
  static const double buttonHeight = 54;
  static const double navBarHeight = 68;
}
