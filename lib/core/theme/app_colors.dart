import 'package:flutter/material.dart';

/// Shine Gold colours, taken from the logo. Each colour has one job.
///
/// * [leaf]: the brand, the main button, anything finished or healthy.
/// * [sun]: today, and what needs the person now. Always with [ink] on top.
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

  // Text
  static const ink = Color(0xFF14251B);
  static const textPrimary = ink;
  static const textSecondary = Color(0xFF45574B);
  static const textMuted = Color(0xFF5A6B60);

  // Surfaces
  static const canvas = Color(0xFFF5F8F2);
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

  // Older names, kept while screens move to the ones above.
  static const primary = leaf;
  static const primaryBright = leaf;
  static const primarySoft = leafSoft;
  static const primaryDark = leafDeep;
  static const secondary = leaf;
  static const secondarySoft = leaf;
  static const secondaryMuted = leafSoft;
  static const fieldGreen = leaf;
  static const canvasDeep = canvas;
  static const surfaceWarm = surfaceCard;
  static const surfaceElevated = surfaceSunken;
  static const borderSubtle = hairline;
  static const shadowLight = Color(0x1414251B);
  static const shadowGold = Color(0x1414251B);

  static const gradientBrand = LinearGradient(colors: [leaf, leaf]);
  static const gradientHeader = LinearGradient(colors: [leaf, leaf]);
  static const gradientCanvas = LinearGradient(colors: [canvas, canvas]);

  static const double cardRadius = 16;

  /// The one resting shadow: enough to lift white off the canvas.
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0D14251B), blurRadius: 6, offset: Offset(0, 2)),
  ];

  static BoxDecoration cardDecoration({
    Color? color,
    Color? borderColor,
    double? radius,
  }) =>
      BoxDecoration(
        color: color ?? surfaceCard,
        borderRadius: BorderRadius.circular(radius ?? cardRadius),
        border: Border.all(color: borderColor ?? hairline),
        boxShadow: cardShadow,
      );
}
