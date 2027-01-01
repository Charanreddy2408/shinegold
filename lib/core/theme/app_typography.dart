import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// One type scale: 44 for the one number a page is about, then 32, 24, 20, 17,
/// 15, 13, with 12 only under nav icons.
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
      double height, {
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
          height: tallScript ? (height < 1.45 ? 1.45 : height + 0.1) : height,
          letterSpacing: tallScript ? 0 : tracking,
          color: color,
          fontFeatures: const [FontFeature.tabularFigures()],
        );

    const medium = FontWeight.w500;
    const semi = FontWeight.w600;
    const bold = FontWeight.w700;

    return TextTheme(
      displayLarge: style(44, bold, 1.1, tracking: -1),
      displayMedium: style(32, bold, 1.15, tracking: -0.5),
      displaySmall: style(32, bold, 1.15, tracking: -0.5),
      headlineLarge: style(24, bold, 1.25, tracking: -0.3),
      headlineMedium: style(24, bold, 1.25, tracking: -0.3),
      headlineSmall: style(20, bold, 1.3, tracking: -0.2),
      titleLarge: style(20, semi, 1.3, tracking: -0.2),
      titleMedium: style(17, semi, 1.35),
      titleSmall: style(15, semi, 1.35),
      bodyLarge: style(17, medium, 1.45),
      bodyMedium: style(15, medium, 1.45, color: AppColors.textSecondary),
      bodySmall: style(13, medium, 1.45, color: AppColors.textMuted),
      labelLarge: style(15, semi, 1.3),
      labelMedium: style(13, semi, 1.3, color: AppColors.textSecondary),
      labelSmall: style(13, medium, 1.3, color: AppColors.textMuted),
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
