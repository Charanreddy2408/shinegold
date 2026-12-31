import 'dart:async';
import 'dart:math' show Point;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/utils/geo_area.dart';
import '../../../shared/utils/geocoding_service.dart';
import '../../../shared/utils/india_map_bounds.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/map_base.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_toast.dart';

/// A full-screen map where every tap marks a corner of the farm's land.
/// Returns the corners.
class FarmBoundaryPickerScreen extends ConsumerStatefulWidget {
  const FarmBoundaryPickerScreen({
    super.key,
    this.corners = const [],
    this.position,
  });

  final List<LatLng> corners;
  final LatLng? position;

  @override
  ConsumerState<FarmBoundaryPickerScreen> createState() =>
      _FarmBoundaryPickerScreenState();
}

class _FarmBoundaryPickerScreenState
    extends ConsumerState<FarmBoundaryPickerScreen> {
  static const _closeZoom = 16.5;
  static const _searchDelay = Duration(milliseconds: 450);

  final _map = MapController();
  final _query = TextEditingController();
  final _queryFocus = FocusNode();

  /// Drawn on its own, so dragging a corner never rebuilds the whole page.
  late final _corners = ValueNotifier<List<LatLng>>(widget.corners);
  final _before = <List<LatLng>>[];

  /// Null while the search box is empty or too short.
  Future<List<GeocodingResult>>? _places;
  Timer? _searchDebounce;

  bool _locating = false;
  bool _notFound = false;

  /// Once the person has moved the map, it stays where they put it.
  bool _moved = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _findMe());
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _query.dispose();
    _queryFocus.dispose();
    _corners.dispose();
    _map.dispose();
    super.dispose();
  }

  /// Goes to where the person is. On opening ([asked] false) it does so only
  /// when there is nothing better to look at.
  Future<void> _findMe({bool asked = false}) async {
    if (_locating) return;
    setState(() => _locating = true);
    await ref.read(locationProvider.notifier).requestLocation();
    if (!mounted) return;
    final at = _position(ref.read(locationProvider));
    setState(() {
      _locating = false;
      _notFound = at == null;
    });
    if (at == null) {
      if (asked) _say(context.l10n.couldNotFindYou);
    } else if (!IndiaMapBounds.contains(at)) {
      if (asked || !_moved) _say(context.l10n.yourGpsOutsideIndiaSearch);
    } else if (asked || (!_moved && _corners.value.isEmpty)) {
      _map.move(at, _closeZoom);
    }
  }

  LatLng? _position(LocationState state) {
    final at = state.position;
    return at == null ? widget.position : LatLng(at.latitude, at.longitude);
  }

  void _say(String message) => showShineToast(context, message, isError: true);

  // ---- corners

  void _change(List<LatLng> corners) {
    _before.add(_corners.value);
    _corners.value = corners;
  }

  void _onTap(TapPosition _, LatLng at) {
    // The first tap outside an open search only closes it.
    if (_queryFocus.hasFocus || _places != null) return _closeSearch();
    if (!IndiaMapBounds.contains(at)) {
      return _say(context.l10n.farmBoundaryMustBeInIndia);
    }
    unawaited(HapticFeedback.selectionClick());
    _change([..._corners.value, at]);
  }

  void _undo() => _corners.value = _before.removeLast();

  void _save() {
    final corners = _corners.value;
    if (GeoArea.spanKm(corners) > maxFarmKm) {
      return _say(context.l10n.boundaryTooLarge(maxFarmKm));
    }
    Navigator.of(context).pop(corners);
  }

  // ---- search

  void _onQuery(String text) {
    _searchDebounce?.cancel();
    if (text.trim().length < 3) {
      if (_places != null) setState(() => _places = null);
      return;
    }
    _searchDebounce = Timer(_searchDelay, () {
      final places = GeocodingService(dio: ref.read(dioClientProvider).dio)
          .search(text)
          .then(
            (all) => [
              for (final place in all)
                if (IndiaMapBounds.contains(place.point)) place,
            ],
          );
      setState(() => _places = places);
    });
  }

  void _closeSearch() {
    _searchDebounce?.cancel();
    _queryFocus.unfocus();
    setState(() => _places = null);
  }

  void _goTo(GeocodingResult place) {
    _query.text = place.displayName.split(',').first;
    _closeSearch();
    _moved = true;
    _map.move(place.point, 15);
  }

  void _zoom(double by) {
    final camera = _map.camera;
    _map.move(camera.center, camera.clampZoom(camera.zoom + by));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final me = _position(ref.watch(locationProvider));
    return Scaffold(
      // The keyboard slides over the map instead of squashing it.
      resizeToAvoidBottomInset: false,
      bottomNavigationBar: ValueListenableBuilder(
        valueListenable: _corners,
        builder: (_, corners, __) => _Panel(
          count: corners.length,
          help: corners.isEmpty && _notFound
              ? l10n.couldNotFindYou
              : corners.isEmpty
                  ? null
                  : l10n.dragCornerToMove,
          onUndo: _before.isEmpty ? null : _undo,
          onClear: corners.isEmpty ? null : () => _change(const []),
          onSave: _save,
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: _options(me),
            children: [
              const MapTiles(),
              if (me != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: me,
                      width: 24,
                      height: 24,
                      child: _Me(label: l10n.currentLocation),
                    ),
                  ],
                ),
              ValueListenableBuilder(
                valueListenable: _corners,
                builder: (_, corners, __) => Stack(
                  children: [
                    if (corners.length > 1) _land(corners),
                    MarkerLayer(
                      markers: [
                        for (final (i, corner) in corners.indexed)
                          Marker(
                            // The same corner keeps its finger while it moves.
                            key: ValueKey(i),
                            point: corner,
                            width: 48,
                            height: 48,
                            child: _Corner(
                              number: i + 1,
                              at: corner,
                              onPicked: () => _before.add(_corners.value),
                              onMoved: (to) => _corners.value = [
                                ..._corners.value,
                              ]..[i] = to,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Align(
            alignment: AlignmentDirectional.bottomStart,
            child: MapCredit(),
          ),
          PositionedDirectional(
            end: AppSpacing.lg,
            bottom: AppSpacing.lg,
            child: Column(
              spacing: AppSpacing.sm,
              children: [
                _MapButton(
                  icon: Icons.add_rounded,
                  label: l10n.zoomIn,
                  onTap: () => _zoom(1),
                ),
                _MapButton(
                  icon: Icons.remove_rounded,
                  label: l10n.zoomOut,
                  onTap: () => _zoom(-1),
                ),
                _MapButton(
                  icon: Icons.my_location_rounded,
                  label: l10n.recenterOnMyLocation,
                  busy: _locating,
                  onTap: () => _findMe(asked: true),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 728),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.sm,
                    children: [
                      Row(
                        spacing: AppSpacing.sm,
                        children: [
                          _MapButton(
                            icon: Icons.arrow_back_rounded,
                            size: 56,
                            label: MaterialLocalizations.of(context)
                                .backButtonTooltip,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          Expanded(
                            child: Focus(
                              focusNode: _queryFocus,
                              child: ShineSearchBar(
                                controller: _query,
                                hint: l10n.searchVillageDistrict,
                                onChanged: _onQuery,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_places != null)
                        Flexible(
                          child: _Places(places: _places!, onChosen: _goTo),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  MapOptions _options(LatLng? me) {
    final start = me != null && IndiaMapBounds.contains(me) ? me : null;
    return MapOptions(
      initialCenter: start ?? IndiaMapBounds.center,
      initialZoom: start == null ? IndiaMapBounds.overviewZoom : _closeZoom,
      initialCameraFit: widget.corners.isEmpty
          ? null
          : CameraFit.coordinates(
              coordinates: widget.corners,
              padding: const EdgeInsets.fromLTRB(64, 128, 80, 64),
              maxZoom: 18,
            ),
      minZoom: 4.5,
      maxZoom: 19,
      backgroundColor: AppColors.leafSoft,
      cameraConstraint:
          CameraConstraint.containCenter(bounds: IndiaMapBounds.bounds),
      interactionOptions: const InteractionOptions(
        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
      ),
      onPositionChanged: (_, byHand) => _moved = _moved || byHand,
      onTap: _onTap,
    );
  }

  Widget _land(List<LatLng> corners) => corners.length == 2
      ? PolylineLayer(
          polylines: [
            Polyline(points: corners, color: AppColors.leaf, strokeWidth: 3),
          ],
        )
      : PolygonLayer(
          polygons: [
            Polygon(
              points: corners,
              color: AppColors.leaf.withValues(alpha: 0.22),
              borderColor: AppColors.leaf,
              borderStrokeWidth: 3,
            ),
          ],
        );
}

/// What to do now, how many corners there are, and the way on.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.count,
    required this.help,
    required this.onUndo,
    required this.onClear,
    required this.onSave,
  });

  final int count;
  final String? help;
  final VoidCallback? onUndo;
  final VoidCallback? onClear;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return BottomAction(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 0
                      ? l10n.tapMapAtEachCorner
                      : l10n.cornersMarked(count),
                  style: text.titleMedium,
                ),
                if (help != null) Text(help!, style: text.bodyMedium),
              ],
            ),
          ),
          if (onUndo != null || onClear != null)
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: ShineSecondaryButton(
                    label: l10n.undoLabel,
                    icon: Icons.undo_rounded,
                    onPressed: onUndo,
                  ),
                ),
                Expanded(
                  child: ShineSecondaryButton(
                    label: l10n.clearLabel,
                    onPressed: onClear,
                  ),
                ),
              ],
            ),
          ShinePrimaryButton(
            label: count < 3
                ? l10n.markMoreCorners(3 - count)
                : l10n.confirmBoundaryButton,
            onPressed: count < 3 ? null : onSave,
          ),
        ],
      ),
    );
  }
}

/// One corner. It follows the finger exactly while it is dragged.
class _Corner extends StatefulWidget {
  const _Corner({
    required this.number,
    required this.at,
    required this.onPicked,
    required this.onMoved,
  });

  final int number;
  final LatLng at;
  final VoidCallback onPicked;
  final ValueChanged<LatLng> onMoved;

  @override
  State<_Corner> createState() => _CornerState();
}

class _CornerState extends State<_Corner> {
  /// Where the corner is on the screen while it is held.
  Offset? _held;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final size = _held == null ? 20.0 : 32.0;
    return Semantics(
      label: context.l10n.cornerNumber(widget.number),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // A tap on a corner must not add another one under it.
        onTap: () {},
        onPanStart: (_) {
          final at = camera.latLngToScreenPoint(widget.at);
          widget.onPicked();
          setState(() => _held = Offset(at.x, at.y));
        },
        onPanUpdate: (drag) {
          final to = _held! + drag.delta;
          _held = to;
          widget.onMoved(camera.pointToLatLng(Point(to.dx, to.dy)));
        },
        onPanEnd: (_) => setState(() => _held = null),
        onPanCancel: () => setState(() => _held = null),
        child: Center(
          child: SizedBox.square(
            dimension: size,
            child: const DecoratedBox(
              decoration: ShapeDecoration(
                color: AppColors.leaf,
                shape: CircleBorder(
                  side: BorderSide(color: Colors.white, width: 3),
                ),
                shadows: AppColors.cardShadow,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Me extends StatelessWidget {
  const _Me({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        child: const DecoratedBox(
          decoration: ShapeDecoration(
            color: AppColors.info,
            shape: CircleBorder(side: BorderSide(color: Colors.white, width: 4)),
            shadows: AppColors.cardShadow,
          ),
        ),
      );
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = 48,
    this.busy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final double size;
  final bool busy;

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: onTap,
        tooltip: label,
        style: IconButton.styleFrom(
          fixedSize: Size.square(size),
          backgroundColor: AppColors.surfaceCard,
          foregroundColor: AppColors.leaf,
          shape: AppTheme.shape(
            AppSpacing.radiusMd,
            side: const BorderSide(color: AppColors.field),
          ),
        ),
        icon: busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(icon),
      );
}

/// What the search found, or why it found nothing.
class _Places extends StatelessWidget {
  const _Places({required this.places, required this.onChosen});

  final Future<List<GeocodingResult>> places;
  final ValueChanged<GeocodingResult> onChosen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: AppColors.surfaceCard,
      shape: AppTheme.shape(
        AppSpacing.radiusLg,
        side: const BorderSide(color: AppColors.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: FutureBuilder(
        future: places,
        builder: (context, found) {
          if (found.connectionState != ConnectionState.done) {
            return const LinearProgressIndicator();
          }
          final list = found.data ?? const [];
          if (list.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  found.hasError ? l10n.locationSearchFailed : l10n.noPlaceFound,
                ),
              ),
            );
          }
          return ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(),
            itemBuilder: (_, i) {
              final [name, ...rest] = list[i].displayName.split(', ');
              return ListTile(
                minTileHeight: 56,
                title: Text(name),
                subtitle: rest.isEmpty ? null : Text(rest.join(', ')),
                onTap: () => onChosen(list[i]),
              );
            },
          );
        },
      ),
    );
  }
}
