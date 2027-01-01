import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_spacing.dart';
import 'package:shine_gold/core/theme/app_typography.dart';

/// The 8 point grid and the type scale, kept by a test because one odd number
/// at a time is how they get lost.
void main() {
  test('gaps, corners and controls are on the 8 point scale', () {
    expect(AppSpacing.xs, 4, reason: 'the half step');
    for (final size in [
      AppSpacing.sm,
      AppSpacing.lg,
      AppSpacing.xxl,
      AppSpacing.xxxl,
      AppSpacing.radiusSm,
      AppSpacing.radiusMd,
      AppSpacing.radiusLg,
      AppSpacing.radiusXl,
      AppSpacing.touchTarget,
      AppSpacing.buttonHeight,
      AppSpacing.navBarHeight,
    ]) {
      expect(size % 8, 0, reason: '$size');
    }
  });

  for (final tall in [false, true]) {
    test('text keeps to the type scale, tall script: $tall', () {
      final t = AppTypography.build(tallScript: tall);
      for (final style in <TextStyle?>[
        t.displayLarge, t.displayMedium, t.displaySmall, //
        t.headlineLarge, t.headlineMedium, t.headlineSmall,
        t.titleLarge, t.titleMedium, t.titleSmall,
        t.bodyLarge, t.bodyMedium, t.bodySmall,
        t.labelLarge, t.labelMedium, t.labelSmall,
      ]) {
        expect([40, 32, 24, 20, 16, 14, 12], contains(style!.fontSize));
        final line = style.fontSize! * style.height!;
        expect(line, closeTo((line / 4).round() * 4, 0.001));
      }
    });
  }

  test('no screen types its own gap or text size', () {
    // The greeting is lettering, not text. The report is paper, not a screen.
    const own = ['app_typography.dart', 'visit_report_pdf.dart'];
    const lettering = ['welcome_word.dart', 'language_rows.dart'];
    final size = RegExp(r'fontSize: *\d');
    final gap = RegExp(
      r'(EdgeInsets(?:Directional)?\.\w+\(|(?:runS|s)pacing: |'
      r'(?:horizontal|vertical): |SizedBox\((?:width|height): )(\d+(?:\.\d+)?)',
    );
    final wrong = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      final name = file.uri.pathSegments.last;
      if (file is! File || !name.endsWith('.dart') || own.contains(name)) {
        continue;
      }
      for (final (i, line) in file.readAsLinesSync().indexed) {
        final at = '${file.path}:${i + 1} ${line.trim()}';
        if (size.hasMatch(line) &&
            !lettering.contains(name) &&
            // Shown when the theme itself is what broke, and a strut that has
            // to repeat the style next to it.
            !['broken_part.dart', 'sky_tabs.dart'].contains(name)) {
          wrong.add(at);
        }
        for (final match in gap.allMatches(line)) {
          final n = double.parse(match[2]!);
          // 2 is the width of a drawn line, not a gap.
          if (n > 2 && n % 4 != 0) wrong.add(at);
        }
      }
    }
    expect(wrong, isEmpty);
  });
}
