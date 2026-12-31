import 'dart:async';
import 'dart:io' show Directory;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/action_key.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/pending_visit.dart';
import '../../../data/models/visit.dart';
import '../../../data/models/visit_form.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/visit_sync_provider.dart';
import '../../../shared/services/farm_brief_cache.dart';
import '../../../shared/services/offline_visit_store.dart';
import '../../../shared/services/visit_form_cache.dart';
import '../../../shared/services/visit_sync_service.dart';
import '../../../shared/utils/photo_picker.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/ux_components.dart';
import '../../visits/presentation/widgets/dynamic_visit_form.dart';
import '../../visits/presentation/widgets/visit_form_prefill_card.dart';
import '../../../shared/utils/l10n_ext.dart';

class CheckinScreen extends ConsumerStatefulWidget {
  const CheckinScreen({super.key, required this.farmId});

  final String farmId;

  @override
  ConsumerState<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends ConsumerState<CheckinScreen> {
  final _pageController = PageController();
  int _step = 0;
  Visit? _visit;

  /// One start, whether it goes out now or is synced later.
  final _actionKey = newActionKey();
  late final VisitSyncService _visitSync = ref.read(visitSyncServiceProvider);
  VisitFormContext? _formContext;
  FormAnswersMap _answers = {};
  Map<String, String> _fieldErrors = {};
  bool _loading = false;
  bool _recording = false;
  bool _voiceMarked = false;
  bool _submitted = false;
  bool _cancelling = false;
  bool _offlineMode = false;
  String? _voicePath;
  String? _uploadedVoiceUrl;
  final _audioRecorder = AudioRecorder();
  String? _apiErrorMessage;
  final List<XFile> _photos = [];
  String? _farmName;
  double? _farmLat;
  double? _farmLng;
  Timer? _saveDebounce;
  Timer? _voiceLimitTimer;
  Timer? _voiceTickTimer;
  Duration _voiceElapsed = Duration.zero;
  bool _stoppingVoice = false;

  /// Keep in sync with backend Settings.MAX_VOICE_NOTE_SECONDS.
  static const maxVoiceNoteDuration = Duration(seconds: 150);

  static const _stepCount = 4;

  List<String> _stepLabels(BuildContext context) => [
        context.l10n.startLabel,
        context.l10n.reportLabel,
        context.l10n.mediaLabel,
        context.l10n.submit,
      ];

  @override
  void initState() {
    super.initState();
    _visitSync;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cleanupStaleVisits();
      _recoverLostPhoto();
    });
  }

  /// Android kills memory-hungry apps while the camera is open. Reclaim the
  /// capture on the way back instead of losing it silently.
  Future<void> _recoverLostPhoto() async {
    final recovered = await PhotoPicker.recoverLostPhoto();
    if (recovered == null || !mounted) return;
    if (_photos.length >= 5) return;
    setState(() => _photos.add(recovered));
  }

  Future<void> _cleanupStaleVisits() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      final ongoing =
          await ref.read(visitRepositoryProvider).getOngoingVisit(user.id);
      if (ongoing == null) return;

      final now = DateTime.now();
      final started = ongoing.startedAt.toLocal();
      final sameDay = started.year == now.year &&
          started.month == now.month &&
          started.day == now.day;
      final sameFarm = ongoing.farmId == widget.farmId;
      if (!sameFarm || !sameDay) {
        await _visitSync.releaseOpenVisit(user.id);
      }
    } catch (e) {
      // Non-fatal cleanup — keep going into check-in (including offline).
      debugPrint('Stale visit cleanup skipped: $e');
    }
  }

  Future<void> _cancelActiveVisit() async {
    if (_submitted || _visit == null || _cancelling) return;
    if (_offlineMode) {
      // Local-only session — nothing to cancel on the server.
      _cancelling = false;
      return;
    }
    _cancelling = true;
    try {
      await ref.read(visitRepositoryProvider).cancelVisit(_visit!.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.couldNotCancelVisit(formatApiError(e)),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
    _cancelling = false;
  }

  Future<void> _handleExit() async {
    if (_recording) {
      await _stopVoiceRecording(upload: false);
    }
    await _cancelActiveVisit();
    if (mounted) context.pop();
  }

  @override
  void dispose() {
    _visitSync.visitOnScreen = null;
    _saveDebounce?.cancel();
    _clearVoiceTimers();
    _pageController.dispose();
    unawaited(_audioRecorder.dispose());
    super.dispose();
  }

  void _clearVoiceTimers() {
    _voiceLimitTimer?.cancel();
    _voiceLimitTimer = null;
    _voiceTickTimer?.cancel();
    _voiceTickTimer = null;
  }

  void _startVoiceTimers() {
    _clearVoiceTimers();
    final startedAt = DateTime.now();
    _voiceElapsed = Duration.zero;
    _voiceTickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_recording) return;
      final elapsed = DateTime.now().difference(startedAt);
      setState(() => _voiceElapsed = elapsed);
      if (elapsed >= maxVoiceNoteDuration) {
        unawaited(_stopVoiceRecording(upload: true, autoStopped: true));
      }
    });
    _voiceLimitTimer = Timer(maxVoiceNoteDuration, () {
      if (!_recording) return;
      unawaited(_stopVoiceRecording(upload: true, autoStopped: true));
    });
  }

  void _clearApiError() {
    if (_apiErrorMessage != null) setState(() => _apiErrorMessage = null);
  }

  void _showValidationFeedback(int missingCount) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          missingCount == 1
              ? '1 required field still needs your answer'
              : '$missingCount required fields still need your answers',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryDark,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  bool _runFormValidation({bool showFeedback = true}) {
    if (_formContext == null) return true;
    final errors = DynamicVisitForm.validateRequired(
      context,
      _formContext!.template,
      _answers,
    );
    setState(() {
      _fieldErrors = errors;
      _apiErrorMessage = null;
    });
    if (errors.isNotEmpty && showFeedback) {
      _showValidationFeedback(errors.length);
    }
    return errors.isEmpty;
  }

  Future<void> _startVisit() async {
    setState(() {
      _loading = true;
      _apiErrorMessage = null;
    });
    try {
      final user = ref.read(currentUserProvider)!;
      final loc = ref.read(locationProvider);

      String farmName;
      double farmLat;
      double farmLng;

      try {
        final farm =
            await ref.read(farmRepositoryProvider).getFarmById(widget.farmId);
        if (farm == null) {
          setState(() => _apiErrorMessage = context.l10n.farmNotFound);
          return;
        }
        farmName = farm.name;
        farmLat = farm.latitude;
        farmLng = farm.longitude;
        unawaited(
          FarmBriefCache.instance.save(
            id: farm.id,
            name: farm.name,
            latitude: farm.latitude,
            longitude: farm.longitude,
          ),
        );
      } catch (e) {
        if (!isNetworkError(e)) rethrow;
        final brief = await FarmBriefCache.instance.load(widget.farmId);
        if (brief == null) {
          setState(
            () => _apiErrorMessage = context.l10n.noInternetFarmNotCached,
          );
          return;
        }
        farmName = brief.name;
        farmLat = brief.latitude;
        farmLng = brief.longitude;
      }

      _farmName = farmName;
      _farmLat = farmLat;
      _farmLng = farmLng;
      final lat = loc.position?.latitude ?? farmLat;
      final lng = loc.position?.longitude ?? farmLng;

      try {
        if (!await _visitSync.releaseOpenVisit(user.id)) {
          // A saved visit is still being sent. Send it first; if it cannot go
          // yet, keep this one on the phone rather than throw either away.
          await ref.read(visitSyncCoordinatorProvider).syncNow();
          if (!await _visitSync.releaseOpenVisit(user.id)) {
            if (await _beginOfflineVisit(
              userName: user.name,
              latitude: lat,
              longitude: lng,
            )) {
              _goToStep(1);
            }
            return;
          }
        }

        _visit = await ref.read(visitRepositoryProvider).startVisit(
              farmId: widget.farmId,
              farmName: farmName,
              executiveId: user.id,
              executiveName: user.name,
              latitude: lat,
              longitude: lng,
              actionKey: _actionKey,
            );
        _visitSync.visitOnScreen = _visit!.id;

        _formContext = await ref
            .read(visitRepositoryProvider)
            .getVisitFormContext(_visit!.id);
        _offlineMode = false;
        _goToStep(1);
      } catch (e) {
        if (!isNetworkError(e)) rethrow;
        final started = await _beginOfflineVisit(
          userName: user.name,
          latitude: lat,
          longitude: lng,
        );
        if (!started) return;
        _goToStep(1);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.offlineModeSyncLater,
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      setState(() => _apiErrorMessage = formatApiError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Starts a local-only visit using the cached form template.
  Future<bool> _beginOfflineVisit({
    required String userName,
    required double latitude,
    required double longitude,
  }) async {
    final template = await VisitFormCache.instance.loadTemplate();
    if (template == null) {
      setState(
        () => _apiErrorMessage = context.l10n.noInternetNoFormCached,
      );
      return false;
    }

    final localId = 'local-$_actionKey';
    final now = DateTime.now();
    _offlineMode = true;
    _visit = Visit(
      id: localId,
      farmId: widget.farmId,
      farmName: _farmName ?? 'Farm',
      executiveId: ref.read(currentUserProvider)?.id ?? '',
      executiveName: userName,
      startedAt: now,
      status: VisitStatus.ongoing,
      latitude: latitude,
      longitude: longitude,
      syncStatus: SyncStatus.pendingSync,
    );
    _formContext = VisitFormContext(
      template: template,
      prefill: VisitFormPrefill(
        executiveName: userName,
        visitDate: now.toIso8601String().split('T').first,
        checkinTime: now,
      ),
    );
    return true;
  }

  void _onAnswersChanged(FormAnswersMap answers) {
    setState(() {
      _answers = answers;
      if (_fieldErrors.isNotEmpty) {
        _fieldErrors = Map.fromEntries(
          _fieldErrors.entries.where((e) {
            final raw = answers[e.key];
            if (raw == null) return true;
            if (raw is String && raw.trim().isEmpty) return true;
            if (raw is List && raw.isEmpty) return true;
            return false;
          }),
        );
      }
    });
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 800), _saveFormProgress);
  }

  Future<void> _saveFormProgress() async {
    if (_visit == null || _formContext == null || _offlineMode) return;
    try {
      final entries = DynamicVisitForm.toFormAnswers(
        _formContext!.template,
        _answers,
      );
      if (entries.isEmpty) return;
      await ref.read(visitRepositoryProvider).saveVisitForm(
            visitId: _visit!.id,
            formAnswers: entries,
          );
    } catch (e) {
      debugPrint('Autosave visit form failed: $e');
    }
  }

  RecordConfig get _voiceRecordConfig {
    if (kIsWeb) {
      return const RecordConfig(encoder: AudioEncoder.wav);
    }
    return const RecordConfig(
      encoder: AudioEncoder.aacLc,
      sampleRate: 44100,
      bitRate: 128000,
      numChannels: 1,
    );
  }

  Future<void> _toggleVoiceRecording() async {
    if (_recording) {
      await _stopVoiceRecording(upload: true);
      return;
    }

    if (!kIsWeb) {
      var hasPermission = await _audioRecorder.hasPermission();
      if (!hasPermission) {
        final status = await Permission.microphone.request();
        hasPermission = status.isGranted;
      }
      if (!hasPermission) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.microphonePermissionRequired),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    final path = kIsWeb
        ? 'visit_voice_${const Uuid().v4()}.wav'
        : '${Directory.systemTemp.path}/visit_voice_${const Uuid().v4()}.m4a';

    try {
      await _audioRecorder.start(_voiceRecordConfig, path: path);
      if (!mounted) return;
      setState(() {
        _recording = true;
        _voicePath = path;
        _voiceMarked = false;
        _voiceElapsed = Duration.zero;
      });
      _startVoiceTimers();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not start recording: ${formatApiError(e)}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _stopVoiceRecording({
    required bool upload,
    bool autoStopped = false,
  }) async {
    if (!_recording || _stoppingVoice) return;
    _stoppingVoice = true;
    final recordedFor = _voiceElapsed;
    _clearVoiceTimers();
    try {
      final path = await _audioRecorder.stop();
      if (!mounted) return;
      setState(() {
        _recording = false;
        _voicePath = path;
        _voiceMarked = path != null && path.isNotEmpty;
        _voiceElapsed = Duration.zero;
      });
      if (autoStopped && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.voiceNoteAutoSaved),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      if (upload && path != null && path.isNotEmpty && _visit != null) {
        await _uploadVoiceNote(
          path,
          durationSeconds: recordedFor.inSeconds
              .clamp(1, maxVoiceNoteDuration.inSeconds),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _recording = false;
        _voiceElapsed = Duration.zero;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not stop recording: ${formatApiError(e)}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      _stoppingVoice = false;
    }
  }

  Future<void> _uploadVoiceNote(
    String path, {
    int? durationSeconds,
  }) async {
    if (_visit == null) return;
    if (_offlineMode) {
      // Keep the local path; sync will upload after connectivity returns.
      if (mounted) setState(() => _uploadedVoiceUrl = null);
      return;
    }
    try {
      final uploads = ref.read(uploadServiceProvider);
      final url = kIsWeb || path.startsWith('blob:')
          ? await uploads.uploadXFile(
              file: XFile(
                path,
                mimeType: kIsWeb ? 'audio/wav' : null,
                name: 'visit_voice.wav',
              ),
              context: 'visit_voice',
            )
          : await uploads.uploadFile(
              localPath: path,
              context: 'visit_voice',
            );
      await ref.read(visitRepositoryProvider).saveVisitForm(
            visitId: _visit!.id,
            voiceNotePath: url,
            voiceNoteDurationSeconds: durationSeconds,
          );
      if (mounted) setState(() => _uploadedVoiceUrl = url);
    } catch (e) {
      if (!mounted) return;
      if (isNetworkError(e)) {
        // Keep local path for offline enqueue on submit.
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.voiceSavedLocallyWillUpload),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Voice upload failed: ${formatApiError(e)}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickPhoto() async {
    _clearApiError();
    if (_photos.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.maximum5PhotosAllowed),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final image = await PhotoPicker.pick(context);
    if (image != null && mounted) {
      setState(() => _photos.add(image));
    }
  }

  void _removePhoto(int index) {
    setState(() => _photos.removeAt(index));
  }

  void _goToStep(int step) {
    setState(() {
      _step = step;
      if (step != 1) _apiErrorMessage = null;
    });
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _submit() async {
    if (_visit == null) return;
    if (!_runFormValidation()) {
      _goToStep(1);
      return;
    }

    setState(() {
      _loading = true;
      _apiErrorMessage = null;
    });

    try {
      final loc = ref.read(locationProvider);
      final checkoutLat =
          loc.position?.latitude ?? _visit!.latitude ?? _farmLat ?? 17.385;
      final checkoutLng =
          loc.position?.longitude ?? _visit!.longitude ?? _farmLng ?? 78.4867;

      final formAnswers = _formContext != null
          ? DynamicVisitForm.toFormAnswers(_formContext!.template, _answers)
          : null;
      final actionPlan = _answers['action_plan']?.toString();
      final photoPaths = _photos.map((photo) => photo.path).toList();
      final voicePath = _uploadedVoiceUrl ?? _voicePath;

      if (_offlineMode) {
        await _enqueuePendingVisit(
          checkoutLat: checkoutLat,
          checkoutLng: checkoutLng,
          formAnswers: formAnswers ?? const [],
          photoPaths: photoPaths,
          voiceNotePath: voicePath,
          textNote: actionPlan,
          serverVisitId: null,
        );
        return;
      }

      try {
        await ref.read(visitRepositoryProvider).submitVisit(
              visitId: _visit!.id,
              photos: photoPaths,
              checkoutLat: checkoutLat,
              checkoutLng: checkoutLng,
              voiceNotePath: voicePath,
              textNote: actionPlan,
              formAnswers: formAnswers,
            );
      } catch (e) {
        if (!isNetworkError(e)) rethrow;
        // Dropped mid-submit — keep server visit id so sync resumes there.
        await _enqueuePendingVisit(
          checkoutLat: checkoutLat,
          checkoutLng: checkoutLng,
          formAnswers: formAnswers ?? const [],
          photoPaths: photoPaths,
          voiceNotePath: voicePath,
          textNote: actionPlan,
          serverVisitId: _visit!.id,
        );
        return;
      }

      if (!mounted) return;
      setState(() => _submitted = true);
      bumpAppRefresh(ref);
      unawaited(ref.read(authProvider.notifier).refreshUser());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.visitSubmittedSuccessfully),
          backgroundColor: AppColors.secondary,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _apiErrorMessage = formatApiError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _enqueuePendingVisit({
    required double checkoutLat,
    required double checkoutLng,
    required List<FormAnswerEntry> formAnswers,
    required List<String> photoPaths,
    required String? voiceNotePath,
    required String? textNote,
    required String? serverVisitId,
  }) async {
    final visit = _visit!;
    final localId =
        visit.id.startsWith('local-') ? visit.id : 'local-$_actionKey';

    var pending = PendingVisit(
      localId: localId,
      farmId: visit.farmId,
      farmName: visit.farmName,
      checkinLat: visit.latitude ?? checkoutLat,
      checkinLng: visit.longitude ?? checkoutLng,
      checkinAt: visit.startedAt,
      checkoutLat: checkoutLat,
      checkoutLng: checkoutLng,
      checkoutAt: DateTime.now(),
      formAnswers: formAnswers,
      photoPaths: photoPaths,
      voiceNotePath: voiceNotePath,
      textNote: textNote,
      serverVisitId: serverVisitId,
    );

    pending = await OfflineVisitStore.instance.persistMedia(pending);
    await OfflineVisitStore.instance.enqueue(pending);
    _visitSync.visitOnScreen = null;

    if (!mounted) return;
    setState(() => _submitted = true);
    bumpAppRefresh(ref);
    // Kick sync in case connectivity already recovered.
    unawaited(ref.read(visitSyncCoordinatorProvider).syncNow());

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.visitSavedOfflineSyncLater,
        ),
        backgroundColor: AppColors.info,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _submitted,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleExit();
      },
      child: Scaffold(
      backgroundColor: AppColors.canvasDeep,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _loading ? null : _handleExit,
        ),
        title: Text(
          _farmName ?? context.l10n.farmVisit,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.gradientHeader),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: List.generate(_stepCount, (i) {
                final done = i < _step;
                final active = i == _step;
                return Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 4,
                        margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                        decoration: BoxDecoration(
                          color: done
                              ? AppColors.secondary
                              : active
                                  ? AppColors.primaryBright
                                  : Colors.white.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _stepLabels(context)[i],
                        style: TextStyle(
                          fontSize: 10,
                          color: active
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.75),
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (_offlineMode)
            Container(
              width: double.infinity,
              color: AppColors.info.withValues(alpha: 0.15),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.cloud_off_rounded, size: 18, color: AppColors.info),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(context.l10n.offlineAnswersStayOnDevice,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          if (_apiErrorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: FriendlyErrorBanner(
                message: _apiErrorMessage!,
                icon: Icons.wifi_off_rounded,
                onRetry: _step == 0 ? _startVisit : _submit,
              ),
            ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _StartStep(loading: _loading, onStart: _startVisit),
                _FormStep(
                  formContext: _formContext,
                  answers: _answers,
                  fieldErrors: _fieldErrors,
                  onChanged: _onAnswersChanged,
                  onNext: () {
                    if (_runFormValidation()) {
                      _goToStep(2);
                    }
                  },
                ),
                _MediaStep(
                  photos: _photos,
                  isRecording: _recording,
                  hasVoice: _voiceMarked,
                  voiceElapsed: _voiceElapsed,
                  onAddPhoto: _pickPhoto,
                  onRemovePhoto: _removePhoto,
                  onToggleVoice: _toggleVoiceRecording,
                  onNext: () => _goToStep(3),
                ),
                _SubmitStep(
                  formContext: _formContext,
                  answers: _answers,
                  photos: _photos,
                  hasVoice: _voiceMarked,
                  loading: _loading,
                  onSubmit: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _StartStep extends StatelessWidget {
  const _StartStep({required this.loading, required this.onStart});

  final bool loading;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.secondaryMuted,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.gps_fixed_rounded,
              size: 56,
              color: AppColors.secondary,
            ),
          ),
          SizedBox(height: AppSpacing.xl),
          Text(context.l10n.startVisitButton,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          SizedBox(height: AppSpacing.sm),
          Text(context.l10n.checkinRecordsTimeLocation,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          SizedBox(height: AppSpacing.xxxl),
          ShinePrimaryButton(
            label: context.l10n.startVisitButton,
            isLoading: loading,
            icon: Icons.play_arrow_rounded,
            onPressed: loading ? null : onStart,
          ),
        ],
      ),
    );
  }
}

class _FormStep extends StatefulWidget {
  const _FormStep({
    required this.formContext,
    required this.answers,
    required this.fieldErrors,
    required this.onChanged,
    required this.onNext,
  });

  final VisitFormContext? formContext;
  final FormAnswersMap answers;
  final Map<String, String> fieldErrors;
  final ValueChanged<FormAnswersMap> onChanged;
  final VoidCallback onNext;

  @override
  State<_FormStep> createState() => _FormStepState();
}

class _FormStepState extends State<_FormStep> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _FormStep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fieldErrors.isNotEmpty &&
        oldWidget.fieldErrors.isEmpty &&
        _scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.formContext == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final missingCount = widget.fieldErrors.length;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (missingCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.12),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: AppColors.warning,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              missingCount == 1
                                  ? '1 required field needs your answer below'
                                  : '$missingCount required fields need your answers below',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                VisitFormPrefillCard(prefill: widget.formContext!.prefill),
                SizedBox(height: AppSpacing.lg),
                DynamicVisitForm(
                  template: widget.formContext!.template,
                  answers: widget.answers,
                  fieldErrors: widget.fieldErrors,
                  onChanged: widget.onChanged,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ShinePrimaryButton(
            label: context.l10n.continueToMedia,
            onPressed: widget.onNext,
          ),
        ),
      ],
    );
  }
}

class _MediaStep extends StatelessWidget {
  const _MediaStep({
    required this.photos,
    required this.isRecording,
    required this.hasVoice,
    required this.voiceElapsed,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.onToggleVoice,
    required this.onNext,
  });

  final List<XFile> photos;
  final bool isRecording;
  final bool hasVoice;
  final Duration voiceElapsed;
  final VoidCallback onAddPhoto;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onToggleVoice;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.photosAndVoice,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          SizedBox(height: AppSpacing.xs),
          Text(context.l10n.optionalPhotosVoice,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: photos.length + 1,
              itemBuilder: (context, i) {
                if (i == photos.length) {
                  return InkWell(
                    onTap: onAddPhoto,
                    borderRadius: BorderRadius.circular(14),
                    child: Ink(
                      decoration: AppColors.cardDecoration(radius: 14),
                      child: const Icon(
                        Icons.add_a_photo_outlined,
                        size: 30,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }
                return _VisitPhotoTile(
                  file: photos[i],
                  onRemove: () => onRemovePhoto(i),
                );
              },
            ),
          ),
          SizedBox(height: AppSpacing.md),
          Center(
            child: VoiceRecorderButton(
              isRecording: isRecording,
              elapsed: voiceElapsed,
              maxDuration: _CheckinScreenState.maxVoiceNoteDuration,
              onToggle: onToggleVoice,
            ),
          ),
          if (hasVoice)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: Text(context.l10n.voiceNoteMarked,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          SizedBox(height: AppSpacing.lg),
          ShinePrimaryButton(label: context.l10n.reviewAndSubmit, onPressed: onNext),
        ],
      ),
    );
  }
}

class _SubmitStep extends StatelessWidget {
  const _SubmitStep({
    required this.formContext,
    required this.answers,
    required this.photos,
    required this.hasVoice,
    required this.loading,
    required this.onSubmit,
  });

  final VisitFormContext? formContext;
  final FormAnswersMap answers;
  final List<XFile> photos;
  final bool hasVoice;
  final bool loading;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final requiredCount = formContext?.template.inputQuestions
            .where((q) => q.isRequired)
            .length ??
        0;
    final answeredRequired = formContext?.template.inputQuestions
            .where((q) => q.isRequired && answers.containsKey(q.questionKey))
            .length ??
        0;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.reviewVisit,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          SizedBox(height: AppSpacing.lg),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: AppColors.cardDecoration(radius: AppSpacing.radiusLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ReviewRow(
                    icon: Icons.assignment_outlined,
                    label: context.l10n.reportFields,
                    value: '$answeredRequired / $requiredCount required',
                    highlight: answeredRequired == requiredCount,
                  ),
                  const Divider(height: 24),
                  _ReviewRow(
                    icon: Icons.photo_outlined,
                    label: context.l10n.photosLabel,
                    value: '${photos.length} attached',
                  ),
                  const Divider(height: 24),
                  _ReviewRow(
                    icon: Icons.mic_none_rounded,
                    label: context.l10n.voiceNote,
                    value: hasVoice
                        ? context.l10n.marked
                        : context.l10n.skipped,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: AppSpacing.lg),
          ShinePrimaryButton(
            label: context.l10n.submitVisit,
            isLoading: loading,
            icon: Icons.check_rounded,
            onPressed: loading ? null : onSubmit,
          ),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.primarySoft.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primaryDark, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: highlight
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _VisitPhotoTile extends StatelessWidget {
  const _VisitPhotoTile({
    required this.file,
    required this.onRemove,
  });

  final XFile file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: FutureBuilder<Uint8List>(
            future: file.readAsBytes(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Container(
                  color: AppColors.surfaceElevated,
                  child: const Icon(Icons.broken_image_outlined),
                );
              }
              if (!snapshot.hasData) {
                return Container(
                  color: AppColors.surfaceElevated,
                  child: const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              return Image.memory(
                snapshot.data!,
                fit: BoxFit.cover,
              );
            },
          ),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: Material(
            color: Colors.black54,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onRemove,
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 16, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
