import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// One type scale: 40, 32, 24, 20, 16, 14, 12. Every line is a multiple of 4
/// high, so text keeps to the same grid as the gaps around it.
///
/// - 40 and 32: the one number or sentence a page is about.
/// - 24: the title of a page. 20: the title of a section.
/// - 16: the name of a thing, a button, running text.
/// - 14: what is said about it. 12: captions, graph axes and tab names.
///
/// The lightest weight is 500 because thin strokes vanish in sunlight. Figures
/// are tabular throughout, so counts, acres and timers never shift.
class AppTypography {
  AppTypography._();

  static const String family = 'Anek';
  static const List<String> fallback = ['AnekTelugu', 'AnekKannada'];

  static final TextTheme textTheme = build();

  /// Telugu and Kannada stack marks above and below the letter, so they need
  /// taller lines than Latin or two-line titles collide.
  static TextTheme build({bool tallScript = false}) {
    TextStyle style(
      double size,
      FontWeight weight,
      double line,
      double tallLine, {
      Color color = AppColors.ink,
      double tracking = 0,
    }) =>
        TextStyle(
          fontFamily: family,
          fontFamilyFallback: fallback,
          fontSize: size,
          fontWeight: weight,
          // With the fonts' own middle (see assets/fonts/README.md) this puts
          // the letters of every script in the middle of a button.
          leadingDistribution: TextLeadingDistribution.even,
          height: (tallScript ? tallLine : line) / size,
          letterSpacing: tallScript ? 0 : tracking,
          color: color,
          fontFeatures: const [FontFeature.tabularFigures()],
        );

    const medium = FontWeight.w500;
    const semi = FontWeight.w600;
    const bold = FontWeight.w700;

    const second = AppColors.textSecondary;
    const quiet = AppColors.textMuted;

    return TextTheme(
      displayLarge: style(40, bold, 48, 56, tracking: -1),
      displayMedium: style(32, bold, 40, 48, tracking: -0.5),
      displaySmall: style(32, bold, 40, 48, tracking: -0.5),
      headlineLarge: style(24, bold, 32, 36, tracking: -0.3),
      headlineMedium: style(24, bold, 32, 36, tracking: -0.3),
      headlineSmall: style(20, bold, 28, 32, tracking: -0.2),
      titleLarge: style(20, semi, 28, 32, tracking: -0.2),
      titleMedium: style(16, semi, 24, 24),
      titleSmall: style(14, semi, 20, 24),
      bodyLarge: style(16, medium, 24, 28),
      bodyMedium: style(14, medium, 20, 24, color: second),
      bodySmall: style(12, medium, 16, 20, color: quiet),
      labelLarge: style(14, semi, 20, 20),
      labelMedium: style(14, semi, 20, 20, color: second),
      labelSmall: style(12, medium, 16, 20, color: quiet),
    );
  }

  static final TextStyle statNumber = textTheme.displayLarge!;

  /// Hand-drawn letters for the greeting, and nothing else: the font holds
  /// only the letters of that one word.
  static const TextStyle greeting = TextStyle(
    fontFamily: 'Akaya',
    fontFamilyFallback: ['AkayaTelugu', ...fallback],
    height: 1.25,
    color: AppColors.leafDeep,
  );
}
