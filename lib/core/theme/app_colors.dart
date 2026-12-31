import 'package:flutter/material.dart';

/// Shine Gold colours, taken from the logo. Each colour has one job.
///
/// * [leaf]: the brand, the main button, anything finished or healthy.
/// * [sun]: the main button, today, and what needs the person now. Always with
///   [ink] on top.
/// * [night]: behind every header and the navigation, with white and [sun] on it.
/// * [chart1] to [chart6]: one colour for one thing in a graph or a number tile.
/// * [warning], [error], [info]: state only, never decoration.
///
/// Text pairs are held to 4.5:1 by `test/theme_contrast_test.dart`.
class AppColors {
  AppColors._();

  // From the logo
  static const leaf = Color(0xFF0B5D34);
  static const leafDeep = Color(0xFF084526);
  static const leafSoft = Color(0xFFE3F2E1);
  static const sun = Color(0xFFFFC72C);
  static const sunSoft = Color(0xFFFFF1C7);
  static const sunLight = Color(0xFFFFDC6B);
  static const sunDeep = Color(0xFFF7AE00);

  // The field before sunrise
  static const night = Color(0xFF042218);
  static const nightMid = Color(0xFF08402A);
  static const nightLow = Color(0xFF0F6A3C);
  static const onNight = Color(0xFFFFFFFF);
  static const onNightSoft = Color(0xFFCFE3D3);

  // Graphs, in this order. Checked for colour-blind readers; [chart2] is pale
  // on white, so its number is always written next to it.
  static const chart1 = Color(0xFF12834A);
  static const chart2 = Color(0xFFE0A100);
  static const chart3 = Color(0xFF2F6FDB);
  static const chart4 = Color(0xFFD2482C);
  static const chart5 = Color(0xFF7A4BC2);
  static const chart6 = Color(0xFF0097A7);
  /// One colour for one farm or person, the same everywhere they appear. Deep
  /// enough for white letters.
  static Color identity(String key) {
    const all = [chart1, chart3, chart4, chart5, chart6];
    final sum = key.codeUnits.fold(7, (n, unit) => (n * 31 + unit) & 0xFFFFFF);
    return Color.lerp(all[sum % all.length], night, 0.12)!;
  }

  static const chartOther = Color(0xFF8B978F);

  // Text
  static const ink = Color(0xFF14251B);
  static const textPrimary = ink;
  static const textSecondary = Color(0xFF45574B);
  static const textMuted = Color(0xFF5A6B60);

  // Surfaces
  static const canvas = Color(0xFFF3F6EF);
  static const surfaceCard = Color(0xFFFFFFFF);
  static const surfaceSunken = Color(0xFFEDF2E9);

  // Lines: hairline separates, field edges an input (3:1 or better).
  static const hairline = Color(0xFFDDE5D9);
  static const field = Color(0xFF7A8B80);

  // State
  static const success = leaf;
  static const warning = Color(0xFF9A3B00);
  static const warningSoft = Color(0xFFFFEBDD);
  static const error = Color(0xFFB3201D);
  static const errorSoft = Color(0xFFFDE9E7);
  static const info = Color(0xFF0F5C86);
  static const infoSoft = Color(0xFFE3F1F8);

  static const sunGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [sunLight, sun, sunDeep],
  );
  static const nightGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [night, nightMid, nightLow],
  );

  /// The resting shadow: a close edge and a soft green one further down.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0A042218), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x14084526), blurRadius: 20, offset: Offset(0, 8)),
  ];

  /// Under the main button.
  static const List<BoxShadow> sunShadow = [
    BoxShadow(color: Color(0x59E59A00), blurRadius: 18, offset: Offset(0, 8)),
  ];
}
