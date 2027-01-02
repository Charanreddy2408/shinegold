import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/models/farm_boundary.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/back_home_provider.dart';
import '../../../shared/providers/executive_tab_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/services/answers_draft.dart';
import '../../../shared/utils/geo_area.dart';
import '../../../shared/utils/geocoding_service.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/photo_picker.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/balanced_text.dart';
import '../../../shared/widgets/farm_mark.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/step_form.dart';
import '../../../shared/widgets/ux_components.dart';
import 'onboard_form.dart';
import 'onboard_steps.dart';

/// Brings a new farm and its farmer in, in three short steps.
class OnboardFarmScreen extends ConsumerStatefulWidget {
  const OnboardFarmScreen({super.key, this.isAdminCreate = false});

  /// An admin opens this as a page of its own. For an executive it is a tab.
  final bool isAdminCreate;

  @override
  ConsumerState<OnboardFarmScreen> createState() => _OnboardFarmScreenState();
}

class _OnboardFarmScreenState extends ConsumerState<OnboardFarmScreen>
    with WidgetsBindingObserver {
  static const _tab = 3;
  static const _saveDelay = Duration(milliseconds: 400);

  final _form = OnboardForm();
  final _keys = {for (final field in FarmField.values) field: GlobalKey()};
  final _focus = {for (final field in FarmField.values) field: FocusNode()};
  final _pages = PageController(keepPage: false);
  late final _draft =
      AnswersDraft.newFarm(userId: ref.read(currentUserProvider)?.id ?? '');
  Timer? _saveDebounce;

  int _step = 0;

  /// The steps whose problems are shown, because "next" was tapped on them.
  final _checked = <int>{};

  bool _restored = false;
  bool _typing = false;
  bool _choosingPhoto = false;
  bool _findingAddress = false;

  /// The address the map gave, to know it from one that was typed.
  String? _mapAddress;

  bool _saving = false;
  String? _error;

  /// The farm just saved, with the land as it was marked.
  ({Farm farm, List<LatLng> land})? _added;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_restore());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_saveDebounce?.isActive ?? false) unawaited(_keep());
    _saveDebounce?.cancel();
    _form.dispose();
    for (final node in _focus.values) {
      node.dispose();
    }
    _pages.dispose();
    super.dispose();
  }

  /// The button makes room for the keyboard. On a small phone the field being
  /// typed in would otherwise have none.
  @override
  void didChangeMetrics() {
    final typing = View.of(context).viewInsets.bottom > 0;
    if (typing != _typing) setState(() => _typing = typing);
  }

  // ---- the draft

  Future<void> _restore() async {
    final kept = await _draft.load();
    if (!mounted || kept.isEmpty || _form.toJson().isNotEmpty) return;
    await _form.fill(kept);
    // Low-memory phones may close the app while the camera is open.
    if (kept['choosing_photo'] == true) {
      final photo = await PhotoPicker.recoverLostPhoto();
      if (photo != null) _form.photos.add(photo);
    }
    if (mounted) setState(() => _restored = true);
  }

  Future<void> _keep() {
    _saveDebounce?.cancel();
    final json = _form.toJson();
    return _draft.save({
      ...json,
      if (_choosingPhoto) 'choosing_photo': true,
    });
  }

  void _changed() {
    setState(() {});
    _saveDebounce?.cancel();
    _saveDebounce = Timer(_saveDelay, () => unawaited(_keep()));
  }

  Future<void> _startAgain() async {
    final before = _form.toJson();
    final aadhaar = _form.of(FarmField.aadhaar);
    await _clear();
    if (!mounted) return;
    showShineToast(
      context,
      context.l10n.formCleared,
      onUndo: () async {
        await _form.fill(before);
        _form.text[FarmField.aadhaar]!.text = aadhaar;
        if (mounted) _changed();
      },
    );
  }

  Future<void> _clear() async {
    await _form.fill(const {});
    if (!mounted) return;
    setState(() {
      _restored = false;
      _mapAddress = null;
      _error = null;
      _checked.clear();
    });
    _goTo(0, animate: false);
    await _keep();
  }

  // ---- steps

  String? _errorOf(FarmField field) => _checked.contains(field.step)
      ? _form.problem(field, context.l10n)
      : null;

  /// Tells the tabs whether back belongs to the form: one step back, or
  /// nothing at all while the farm is being saved.
  void _claimBack() {
    if (widget.isAdminCreate) return;
    ref.read(onboardUsesBackProvider.notifier).state = _saving || _step > 0;
  }

  void _goTo(int step, {bool animate = true}) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _step = step);
    _claimBack();
    if (!_pages.hasClients) return;
    if (!animate || AppMotion.reduced(context)) {
      _pages.jumpToPage(step);
    } else {
      unawaited(
        _pages.animateToPage(
          step,
          duration: AppMotion.quick,
          curve: AppMotion.easeOut,
        ),
      );
    }
  }

  void _next() {
    // The last step looks at all of them: a kept form may have lost a date.
    final last = _step == 2;
    final steps = last ? {0, 1, 2} : {_step};
    setState(() => _checked.addAll(steps));
    final missing = FarmField.values
        .where((f) => steps.contains(f.step) && _errorOf(f) != null)
        .firstOrNull;
    if (missing != null) {
      _show(missing);
    } else if (last) {
      unawaited(_save());
    } else {
      _goTo(_step + 1);
    }
  }

  void _show(FarmField field) {
    if (_step != field.step) _goTo(field.step, animate: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[field]?.currentContext;
      if (!mounted || target == null) return;
      if (_form.text.containsKey(field)) _focus[field]!.requestFocus();
      scrollToAnswer(target);
    });
  }

  // ---- the land

  LatLng? get _position {
    final at = ref.read(locationProvider).position;
    return at == null ? null : LatLng(at.latitude, at.longitude);
  }

  Future<void> _openMap() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final corners = await context.push<List<LatLng>>(
      AppRoutes.boundaryPicker,
      extra: BoundaryPickerArgs(corners: _form.land, position: _position),
    );
    if (corners == null || !mounted) return;
    _form.land = corners;
    _changed();
    unawaited(_lookUpAddress(corners));
  }

  /// Fills the address in, unless someone typed their own.
  Future<void> _lookUpAddress(List<LatLng> corners) async {
    bool free() {
      final now = _form.of(FarmField.address);
      return now.isEmpty || now == _mapAddress;
    }

    if (!free()) return;
    setState(() => _findingAddress = true);
    final address = await GeocodingService(dio: ref.read(dioClientProvider).dio)
        .reverseGeocode(GeoArea.centroid(corners))
        .timeout(const Duration(seconds: 8), onTimeout: () => null);
    if (!mounted) return;
    _findingAddress = false;
    // Still about this land, and still not typed over.
    if (address != null && identical(_form.land, corners) && free()) {
      _mapAddress = address;
      _form.text[FarmField.address]!.text = address;
    }
    _changed();
  }

  // ---- photos

  Future<void> _addPhoto() async {
    FocusManager.instance.primaryFocus?.unfocus();
    _choosingPhoto = true;
    await _keep();
    if (!mounted) return;
    final XFile? photo;
    try {
      photo = await PhotoPicker.pick(context);
    } finally {
      _choosingPhoto = false;
    }
    if (!mounted) return;
    if (photo != null) _form.photos.add(photo);
    _changed();
  }

  void _removePhoto(int index) {
    final photo = _form.photos.removeAt(index);
    _changed();
    showShineToast(
      context,
      context.l10n.photoRemoved,
      onUndo: () {
        if (!mounted || _form.photos.length >= OnboardForm.maxPhotos) return;
        _form.photos.insert(index.clamp(0, _form.photos.length), photo);
        _changed();
      },
    );
  }

  // ---- saving

  Future<void> _save() async {
    if (_saving) return;
    final l10n = context.l10n;
    final user = ref.read(currentUserProvider);
    if (user == null) {
      setState(() => _error = l10n.youMustBeSignedInToOnboard);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    _claimBack();
    try {
      final photos = [
        for (final photo in _form.photos)
          _form.uploaded[photo.path] ??= await ref
              .read(uploadServiceProvider)
              .uploadXFile(file: photo, context: 'farm_photo'),
      ];
      final farms = ref.read(farmRepositoryProvider);
      final request = _form.toRequest();
      final farm = widget.isAdminCreate
          ? await farms.createFarmAsAdmin(
              request,
              uploadedPhotoUrls: photos.isEmpty ? null : photos,
              actionKey: _form.actionKey,
            )
          : await farms.onboardFarm(
              request,
              user.id,
              user.name,
              uploadedPhotoUrls: photos.isEmpty ? null : photos,
              actionKey: _form.actionKey,
            );
      if (!mounted) return;
      unawaited(HapticFeedback.mediumImpact());
      bumpAppRefresh(ref);
      setState(() {
        _saving = false;
        _added = (farm: farm, land: _form.land);
      });
      await _clear();
      if (!mounted) return;
      if (widget.isAdminCreate) {
        showShineToast(context, l10n.farmCreatedSuccessfully);
        context.pop();
      } else {
        preloadFarm(ref, farm.id);
        unawaited(ref.read(authProvider.notifier).refreshUser());
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l10n.farmNotSaved(formatApiError(e));
      });
      _claimBack();
      unawaited(_keep());
    }
  }

  List<String> _knownCrops() {
    final counts = <String, int>{};
    for (final farm in ref.watch(farmsProvider).data ?? const <Farm>[]) {
      final crop = farm.crop.trim();
      if (crop.isNotEmpty) counts[crop] = (counts[crop] ?? 0) + 1;
    }
    final crops = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return crops.take(4).toList();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final inFront = widget.isAdminCreate ||
        ref.watch(executiveTabIndexProvider) == _tab;
    // Coming back to the tab later starts a new farm.
    ref.listen(executiveTabIndexProvider, (_, tab) {
      if (tab != _tab && _added != null) setState(() => _added = null);
    });
    final added = _added;
    if (added != null && !widget.isAdminCreate) {
      return _Added(
        farm: added.farm,
        land: added.land,
        onAnother: () => setState(() => _added = null),
      );
    }

    final names = [l10n.landStep, l10n.cropInput, l10n.farmer];
    final missing = FarmField.values
        .where((f) => f.step == _step && _errorOf(f) != null)
        .length;
    final crops = _knownCrops();
    final canGoBack = _step > 0;
    return PopScope(
      canPop: !_saving && (!canGoBack || !inFront),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _goTo(_step - 1);
      },
      child: Scaffold(
        backgroundColor: AppColors.canvas,
        bottomNavigationBar: _typing
            ? null
            : StepAction(
                label: [l10n.nextCrop, l10n.nextFarmerDetails, l10n.saveFarm]
                    [_step],
                missing: missing,
                busy: _saving,
                onPressed: _next,
              ),
        body: AppBackground(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PageHeader(
                leading: canGoBack || widget.isAdminCreate
                    ? IconButton(
                        onPressed: _saving
                            ? null
                            : canGoBack
                                ? () => _goTo(_step - 1)
                                : () => Navigator.of(context).maybePop(),
                        tooltip: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    : null,
                title:
                    widget.isAdminCreate ? l10n.createFarm : l10n.onboardFarm,
                subtitle: l10n.stepOf(_step + 1, names.length, names[_step]),
              ),
              StepProgress(step: _step, count: names.length),
            ],
          ),
          child: Column(
            children: [
              if (_error != null)
                _notice(
                  FriendlyErrorBanner(
                    message: _error!,
                    icon: Icons.error_outline_rounded,
                    onRetry: _save,
                  ),
                )
              else if (_restored && _step == 0)
                _notice(
                  FriendlyErrorBanner(
                    message: l10n.keptYourAnswers,
                    icon: Icons.history_rounded,
                    isError: false,
                    actionLabel: l10n.startAgain,
                    onRetry: _startAgain,
                  ),
                ),
              Expanded(
                child: IgnorePointer(
                  ignoring: _saving,
                  child: PageView.builder(
                    controller: _pages,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: names.length,
                    itemBuilder: (_, step) => OnboardStep(
                      step: step,
                      form: _form,
                      keys: _keys,
                      focus: _focus,
                      errorOf: _errorOf,
                      onChanged: _changed,
                      onOpenMap: _openMap,
                      onAddPhoto: _addPhoto,
                      onRemovePhoto: _removePhoto,
                      addressHelp: _findingAddress
                          ? l10n.findingAddress
                          : _mapAddress != null &&
                                  _form.of(FarmField.address) == _mapAddress
                              ? l10n.addressFromMap
                              : null,
                      knownCrops: crops,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _notice(Widget banner) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: banner,
      );
}

/// The farm is in: its land, its name, and what to do next.
class _Added extends StatelessWidget {
  const _Added({
    required this.farm,
    required this.land,
    required this.onAnother,
  });

  final Farm farm;
  final List<LatLng> land;
  final VoidCallback onAnother;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final still = AppMotion.reduced(context);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                children: [
                  TweenAnimationBuilder(
                    tween: Tween(begin: still ? 1.0 : 0.0, end: 1.0),
                    duration: AppMotion.sheet,
                    curve: AppMotion.easeOut,
                    builder: (_, t, child) => Opacity(
                      opacity: t,
                      child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
                    ),
                    child: FarmMark(
                      farmId: farm.id,
                      name: farm.name,
                      boundary: [for (final c in land) (c.latitude, c.longitude)],
                      size: 128,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Semantics(
                    liveRegion: true,
                    child: BalancedText(
                      l10n.farmAdded(farm.name),
                      textAlign: TextAlign.center,
                      style: text.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${farm.farmer.name} · ${farm.crop}',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  ShinePrimaryButton(
                    label: l10n.viewFarmDetails,
                    onPressed: () => context.push('/farm/${farm.id}'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ShineSecondaryButton(
                    label: l10n.onboardAnother,
                    onPressed: onAnother,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
