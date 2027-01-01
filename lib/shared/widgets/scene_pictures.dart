import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';

/// The real field and the real clouds behind every page, and the program that
/// moves them. Loaded once, before the first page is drawn.
///
/// Whoever paints them listens to this: until they are there, or on a phone
/// that cannot, the sky stays plain.
class ScenePictures extends ChangeNotifier {
  ScenePictures._();

  static final instance = ScenePictures._();

  ui.Image? field;
  ui.Image? clouds;
  ui.Image? wind;
  ui.FragmentProgram? program;
  Future<void>? _loading;

  /// The hills' top and the start of the crop, as a share of the picture.
  static const ridge = 0.05;
  static const crop = 0.266;
  static const shape = 1500 / 902;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    await Future.wait([
      _try(() async => field = await _picture('assets/scene/field.webp')),
      _try(() async => clouds = await _picture('assets/scene/clouds.webp')),
      _try(() async => wind = await _picture('assets/scene/wind.png')),
      _try(
        () async =>
            program = await ui.FragmentProgram.fromAsset('shaders/scene.frag'),
      ),
    ]);
    notifyListeners();
  }

  /// The scene is never worth a broken app.
  static Future<void> _try(Future<void> Function() part) async {
    try {
      await part();
    } catch (error) {
      debugPrint('Scene: $error');
    }
  }

  static Future<ui.Image> _picture(String asset) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  /// The land alone, still: the picture over [size], its hills on top.
  void paintLand(Canvas canvas, Rect area, SkyMoment moment) {
    final field = this.field;
    if (field == null) return;
    final high = area.width / shape;
    final share = (area.height / high).clamp(0.0, 1.0);
    canvas.drawImageRect(
      field,
      Rect.fromLTWH(
        0,
        0,
        field.width.toDouble(),
        field.height * share,
      ),
      Rect.fromLTWH(area.left, area.top, area.width, high * share),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = ColorFilter.mode(moment.onLand, BlendMode.modulate),
    );
  }
}
