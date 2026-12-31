import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/theme/app_colors.dart';

double _ratio(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

/// The app is read outdoors in bright sun, so these pairs may not drift.
void main() {
  const text = <String, (Color, Color)>{
    'main button': (AppColors.ink, AppColors.sunDeep),
    'main button, light end': (AppColors.ink, AppColors.sunLight),
    'text on the hills': (AppColors.onSky, AppColors.hillNear),
    'quiet text on the hills': (AppColors.onSkySoft, AppColors.hillNear),
    'green on the hills': (AppColors.leafDeep, AppColors.hillNear),
    'body on canvas': (AppColors.ink, AppColors.canvas),
    'secondary on canvas': (AppColors.textSecondary, AppColors.canvas),
    'muted on canvas': (AppColors.textMuted, AppColors.canvas),
    'muted on sunken': (AppColors.textMuted, AppColors.surfaceSunken),
    'today': (AppColors.ink, AppColors.sun),
    'waiting': (AppColors.ink, AppColors.sunSoft),
    'done': (AppColors.leaf, AppColors.leafSoft),
    'warning': (AppColors.warning, AppColors.warningSoft),
    'warning on white': (AppColors.warning, AppColors.surfaceCard),
    'error': (AppColors.error, AppColors.errorSoft),
    'info': (AppColors.info, AppColors.infoSoft),
  };
  const shapes = <String, (Color, Color)>{
    'input edge on white': (AppColors.field, AppColors.surfaceCard),
    'input edge on canvas': (AppColors.field, AppColors.canvas),
    'day ring rays, by their rim': (AppColors.sunRim, AppColors.surfaceCard),
  };

  text.forEach((name, pair) {
    test('$name reads at 4.5:1', () {
      expect(_ratio(pair.$1, pair.$2), greaterThanOrEqualTo(4.5));
    });
  });
  for (final sky in SkyMoment.values) {
    test('text reads on the ${sky.name} sky', () {
      for (final color in sky.colors) {
        expect(_ratio(AppColors.onSky, color), greaterThanOrEqualTo(7));
        expect(_ratio(AppColors.onSkySoft, color), greaterThanOrEqualTo(4.5));
        expect(_ratio(AppColors.leaf, color), greaterThanOrEqualTo(4.5));
      }
    });
  }
  shapes.forEach((name, pair) {
    test('$name is visible at 3:1', () {
      expect(_ratio(pair.$1, pair.$2), greaterThanOrEqualTo(3));
    });
  });
}
