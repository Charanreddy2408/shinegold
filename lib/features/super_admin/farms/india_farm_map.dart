import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../data/models/farm.dart';
import '../../../shared/utils/india_map.dart';
import '../../../shared/utils/l10n_ext.dart';

/// Farms on a map of India. States with farms are green, and each farm is a
/// dot at its real place. Choosing a state moves the map to it.
class IndiaFarmMap extends StatelessWidget {
  const IndiaFarmMap({
    super.key,
    required this.map,
    required this.groups,
    this.selected,
    this.onSelected,
    this.onNight = false,
  });

  final IndiaMap map;
  final List<(String?, List<Farm>)> groups;
  final String? selected;

  /// Null when the map is only a picture.
  final ValueChanged<String?>? onSelected;

  /// Gold farms on a dark country, for the night field.
  final bool onNight;

  /// What part of the sheet is in view, in the shape of the box it is shown in.
  Rect _view(double aspect) {
    var view = Offset.zero & IndiaMap.size;
    final state = selected == null ? null : map.named(selected!);
    if (state != null) view = state.path.getBounds().inflate(24);
    final (width, height) = view.width / view.height < aspect
        ? (view.height * aspect, view.height)
        : (view.width, view.width / aspect);
    return Rect.fromCenter(center: view.center, width: width, height: height);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final farming = {
      for (final (state, _) in groups)
        if (state != null) state,
    };
    return Semantics(
      image: true,
      label: l10n.farmsByStateLabel(
        [
          for (final (state, farms) in groups)
            '${state ?? l10n.placeUnknown} ${farms.length}',
        ].join(', '),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          // From wherever the map is now, so a quick second tap never jumps.
          return TweenAnimationBuilder<Rect?>(
            tween: RectTween(end: _view(size.aspectRatio)),
            duration:
                AppMotion.reduced(context) ? Duration.zero : AppMotion.sheet,
            curve: AppMotion.easeInOut,
            builder: (context, view, _) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: onSelected == null
                  ? null
                  : (tap) {
                      final at = view!.topLeft +
                          tap.localPosition * (view.width / size.width);
                      final state = map.stateAt(at);
                      onSelected!(
                        farming.contains(state) && state != selected
                            ? state
                            : null,
                      );
                    },
              child: RepaintBoundary(
                child: CustomPaint(
                  size: size,
                  painter: _MapPainter(
                    map: map,
                    groups: groups,
                    selected: selected,
                    view: view!,
                    onNight: onNight,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter({
    required this.map,
    required this.groups,
    required this.selected,
    required this.view,
    required this.onNight,
  });

  final IndiaMap map;
  final List<(String?, List<Farm>)> groups;
  final String? selected;
  final Rect view;
  final bool onNight;

  static final _farmed = Color.lerp(AppColors.leafSoft, AppColors.leaf, 0.3)!;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / view.width;
    final farming = {
      for (final (state, _) in groups)
        if (state != null) state,
    };
    canvas
      ..clipRect(Offset.zero & size)
      ..scale(scale)
      ..translate(-view.left, -view.top);

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1 / scale
      ..color = onNight ? AppColors.nightMid : AppColors.surfaceCard;
    final land = onNight
        ? AppColors.onNight.withValues(alpha: 0.18)
        : AppColors.hairline;
    final farmed =
        onNight ? AppColors.sun.withValues(alpha: 0.34) : _farmed;
    for (final state in map.states) {
      canvas
        ..drawPath(
          state.path,
          Paint()
            ..color =
                farming.contains(state.name) ? farmed : land,
        )
        ..drawPath(state.path, edge);
    }
    final chosen = selected == null ? null : map.named(selected!);
    if (chosen != null) {
      canvas.drawPath(
        chosen.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 / scale
          ..color = AppColors.leaf,
      );
    }

    // A white rim keeps farms that sit close together apart.
    final radius = (selected == null ? 4.0 : 6.0) / scale;
    for (final (_, farms) in groups) {
      for (final farm in farms) {
        if (farm.latitude == 0 && farm.longitude == 0) continue;
        final at = IndiaMap.place(farm.latitude, farm.longitude);
        if (onNight) {
          canvas.drawCircle(
            at,
            radius * 2.4,
            Paint()..color = AppColors.sun.withValues(alpha: 0.28),
          );
        }
        canvas
          ..drawCircle(
            at,
            radius + 1.5 / scale,
            Paint()..color = onNight ? AppColors.night : Colors.white,
          )
          ..drawCircle(
            at,
            radius,
            Paint()..color = onNight ? AppColors.sunLight : AppColors.leaf,
          );
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.view != view ||
      old.onNight != onNight ||
      old.selected != selected ||
      old.groups != groups ||
      old.map != map;
}
