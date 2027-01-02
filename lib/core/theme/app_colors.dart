import 'package:flutter/material.dart';

/// Shine Gold colours: the greens and golds of the logo, their tints, and
/// nothing else. Each colour has one job.
///
/// * [leaf]: the brand, the main button, anything finished or healthy.
/// * [sun]: the main button, today, and what needs the person now. Always with
///   [ink] on top.
///   A gold pill marks whatever is chosen, everywhere in the app.
/// * [SkyMoment]: behind every header, always light, with [ink] on it.
/// * [chart1] to [chart6]: one colour for one thing in a graph or a number tile.
/// * [warning], [error], [info]: state only, never decoration. [error] is the
///   one colour that is not in the logo: a mistake has to look like one.
///
/// Text pairs are held to 4.5:1 by `test/theme_contrast_test.dart`.
class AppColors {
  AppColors._();

  // From the logo, exactly
  static const leaf = Color(0xFF046A38);
  static const lime = Color(0xFF7DAB1E);
  static const sun = Color(0xFFFDBB12);
  static const sunDeep = Color(0xFFF2A100);

  // The same colours, deeper or paler
  static const leafDeep = Color(0xFF034A28);
  static const leafSoft = Color(0xFFE6F2DA);
  static const sunLight = Color(0xFFFFD65C);
  static const sunSoft = Color(0xFFFFF2CC);

  /// The edge of gold shapes on something pale.
  static const sunRim = Color(0xFFB07000);

  // On the sky, at any time of day
  static const onSky = ink;
  static const onSkySoft = Color(0xFF33493D);

  // The hills between the sky and the page
  static const hillFar = Color(0xFFCFE59A);
  static const hillNear = Color(0xFFA9CF6A);
  static const hillDeep = Color(0xFF5E9F3A);

  // Graphs, in this order: the logo's greens and golds, light next to dark so
  // that colour-blind readers tell neighbours apart. [chart2] and [chart5] are
  // pale on white, so their numbers are always written next to them.
  static const chart1 = leaf;
  static const chart2 = Color(0xFFE5A000);
  static const chart3 = Color(0xFF3E9650);
  static const chart4 = Color(0xFF9A4F00);
  static const chart5 = Color(0xFFA3B818);
  static const chart6 = Color(0xFF6B6A00);

  /// One colour for one farm or person, the same everywhere they appear. Deep
  /// enough for white letters.
  static Color identity(String key) {
    const all = [
      leaf,
      Color(0xFF9A4F00),
      Color(0xFF2C7D43),
      Color(0xFF6B6A00),
      Color(0xFF8A6100),
      Color(0xFF4B7410),
    ];
    final sum = key.codeUnits.fold(7, (n, unit) => (n * 31 + unit) & 0xFFFFFF);
    return all[sum % all.length];
  }

  static const chartOther = Color(0xFF8B978F);

  // Text
  static const ink = Color(0xFF14251B);
  static const textPrimary = ink;
  static const textSecondary = Color(0xFF45574B);
  static const textMuted = Color(0xFF5A6B60);

  // Surfaces
  static const canvas = Color(0xFFF6F7EC);
  static const canvasClear = Color(0x00F6F7EC);
  static const surfaceCard = Color(0xFFFFFFFF);
  static const surfaceSunken = Color(0xFFEFF2E0);

  // Lines: hairline separates, field edges an input (3:1 or better).
  static const hairline = Color(0xFFE0E6D0);
  static const field = Color(0xFF7A8B80);

  /// The edge of the one card of fields on glass.
  static const fieldOnGlass = Color(0xFF7F9A6E);

  // State
  static const success = leaf;
  static const warning = Color(0xFF8A4600);
  static const warningSoft = Color(0xFFFFEECB);
  static const error = Color(0xFFB3201D);
  static const errorSoft = Color(0xFFFDE9E7);
  static const info = Color(0xFF4F6300);
  static const infoSoft = Color(0xFFF1F6D6);

  static const sunGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [sunLight, sun, sunDeep],
  );

  /// A leaf with light through it: the brand's green where it should glow.
  static const leafGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4FA03A), leaf],
  );

  /// The resting shadow: a close edge and a soft green one further down.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0A084526), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x12084526), blurRadius: 24, offset: Offset(0, 8)),
  ];

  /// Above the navigation bar, upwards.
  static const List<BoxShadow> barShadow = [
    BoxShadow(color: Color(0x14084526), blurRadius: 24, offset: Offset(0, -4)),
  ];

  /// Under what floats over the page: the navigation and its bubble.
  static const List<BoxShadow> floatShadow = [
    BoxShadow(color: Color(0x14084526), blurRadius: 4, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x33084526), blurRadius: 32, offset: Offset(0, 8)),
  ];

  /// Under the main button.
  static const List<BoxShadow> sunShadow = [
    BoxShadow(color: Color(0x59E59A00), blurRadius: 18, offset: Offset(0, 8)),
  ];

  /// Under whatever is chosen: light falling on it, not a hard shadow.
  static const List<BoxShadow> chosenShadow = [
    BoxShadow(color: Color(0x4DE59A00), blurRadius: 12, offset: Offset(0, 4)),
  ];
}

/// The light outside, from the clock on the phone. The sky behind every header
/// follows it, and stays pale enough for [AppColors.ink] at any hour.
enum SkyMoment {
  morning(
    [Color(0xFFCFEBAE), Color(0xFFF3F7CB), Color(0xFFFFE38A)],
    AppColors.sun,
  ),
  day(
    [Color(0xFFD3EDAB), Color(0xFFEFF7CC), Color(0xFFFFF0B0)],
    AppColors.sunLight,
  ),
  evening(
    [Color(0xFFFFE08A), Color(0xFFFFEDB4), Color(0xFFFFD873)],
    AppColors.sunDeep,
  ),
  night(
    [Color(0xFFBFDDB0), Color(0xFFDCECC6), Color(0xFFF5F3CF)],
    Color(0xFFFFFFFF),
  );

  const SkyMoment(this.colors, this.light);

  /// From the top down to the hills.
  final List<Color> colors;

  /// The sun, or the moon at night.
  final Color light;

  /// What this light does to the colours of the land.
  Color get onLand => switch (this) {
        morning || day => const Color(0xFFFFFFFF),
        evening => const Color(0xFFFFF4DC),
        night => const Color(0xFFD3E6CF),
      };

  static SkyMoment at(DateTime time) => switch (time.hour) {
        >= 5 && < 11 => morning,
        >= 11 && < 16 => day,
        >= 16 && < 19 => evening,
        _ => night,
      };

  static SkyMoment get now => at(DateTime.now());
}
