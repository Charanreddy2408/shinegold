import 'dart:async';
import 'dart:io' show Directory;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/json_helpers.dart';
import '../../../core/network/action_key.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/pending_visit.dart';
import '../../../data/models/user.dart';
import '../../../data/models/visit.dart';
import '../../../data/models/visit_form.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/providers/visit_sync_provider.dart';
import '../../../shared/services/farm_brief_cache.dart';
import '../../../shared/services/keep_awake.dart';
import '../../../shared/services/offline_visit_store.dart';
import '../../../shared/services/answers_draft.dart';
import '../../../shared/services/visit_form_cache.dart';
import '../../../shared/services/visit_sync_service.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/photo_picker.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/step_form.dart';
import '../../../shared/widgets/ux_components.dart';
import '../../visits/presentation/widgets/dynamic_visit_form.dart';
import 'recorded_time.dart';
import 'visit_steps.dart';
import 'voice_wave.dart';

/// One farm visit: the report, then photos and voice, then a last look.
///
/// Opening the page starts the visit. The tap on "Start visit" that led here
/// was the decision, so it is not asked twice.
class CheckinScreen extends ConsumerStatefulWidget {
  const CheckinScreen({super.key, required this.farmId});

  final String farmId;

  @override
  ConsumerState<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends ConsumerState<CheckinScreen> {
  /// Keep in sync with backend Settings.MAX_VOICE_NOTE_SECONDS.
  /// The one just left, for as long as Undo is on offer.
  static _LeftVisit? _left;

  static const _maxVoice = Duration(seconds: 150);

  /// One start, whether it goes out now or is synced later.
  final _actionKey = newActionKey();
  late final VisitSyncService _visitSync = ref.read(visitSyncServiceProvider);
  late final _visits = ref.read(visitRepositoryProvider);
  late final _user = ref.read(currentUserProvider);
  late final _draft = _user == null
      ? null
      : AnswersDraft.visit(userId: _user.id, farmId: widget.farmId);

  final _pages = PageController();
  final _questionKeys = <String, GlobalKey>{};
  int _step = 0;

  ({String name, double lat, double lng})? _place;
  Visit? _visit;
  VisitFormContext? _form;
  FormAnswersMap _answers = {};
  Map<String, String> _fieldErrors = {};
  Timer? _saveDebounce;

  final List<XFile> _photos = [];

  AudioRecorder? _recorder;

  /// How loud it is at the microphone, from 0 to 1, ten times a second.
  final _loudness = Loudness();
  StreamSubscription<Amplitude>? _hearing;
  AudioRecorder get _audioRecorder => _recorder ??= AudioRecorder();
  StreamSubscription<RecordState>? _recorderState;
  bool _recording = false;

  /// The phone holds the recording back for now.
  bool _voicePaused = false;
  final _recorded = RecordedTime();
  bool _stoppingVoice = false;
  Duration _elapsed = Duration.zero;
  Duration? _voice;
  String? _voicePath;
  String? _uploadedVoiceUrl;
  Timer? _voiceTickTimer;

  bool _starting = false;
  bool _sending = false;
  bool _offlineMode = false;
  String? _error;

  /// Sent, saved for later, or left on purpose. Nothing here needs keeping.
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _visitSync;
    _visits;
    _bringBack();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_startVisit());
      unawaited(_recoverLostPhoto());
    });
  }

  /// Android kills memory-hungry apps while the camera is open. Reclaim the
  /// capture on the way back instead of losing it silently.
  Future<void> _recoverLostPhoto() async {
    final recovered = await PhotoPicker.recoverLostPhoto();
    if (recovered == null || !mounted) return;
    if (_photos.length >= maxVisitPhotos) return;
    setState(() => _photos.add(recovered));
  }

  @override
  void dispose() {
    _visitSync.visitOnScreen = null;
    if (_saveDebounce?.isActive ?? false) {
      _saveDebounce!.cancel();
      if (!_done) unawaited(_draft?.save(_answers));
    }
    _clearVoiceTimers();
    _loudness.dispose();
    _pages.dispose();
    if (_recorder != null) unawaited(_recorder!.dispose());
    super.dispose();
  }

  bool get _hasWork =>
      _answers.isNotEmpty || _photos.isNotEmpty || _voice != null || _recording;

  Future<void> _back() async {
    if (_sending) return;
    if (_step > 0) {
      if (_recording) await _stopVoiceRecording(upload: true);
      if (mounted) _goToStep(_step - 1);
      return;
    }
    _done = true;
    _saveDebounce?.cancel();
    _hasWork ? _leaveWithUndo() : unawaited(_draft?.clear());
    if (!_offlineMode && _visit != null) _cancelOnServer(_visit!.id);
    context.pop();
  }

  /// The visit closes at once, and Undo opens it again with everything in it.
  void _leaveWithUndo() {
    final left = _left = _LeftVisit(
      farmId: widget.farmId,
      answers: _answers,
      photos: _photos,
      voicePath: _voicePath,
      voice: _voice,
    );
    final draft = _draft;
    final router = GoRouter.of(context);
    unawaited(draft?.save(_answers));
    showShineToast(
      context,
      context.l10n.visitDeleted,
      onUndo: () => router.push('/checkin/${left.farmId}'),
      onGone: () {
        // Opened again by hand in the meantime: then it is still needed.
        if (!identical(_left, left)) return;
        _left = null;
        unawaited(draft?.clear());
      },
    );
  }

  /// Everything as it was before the visit was left by mistake.
  void _bringBack() {
    final left = _left;
    _left = null;
    if (left == null || left.farmId != widget.farmId) return;
    _answers = left.answers;
    _photos.addAll(left.photos);
    _voicePath = left.voicePath;
    _voice = left.voice;
  }

  /// Nobody waits for this. If it cannot go out now, the next visit that
  /// starts clears the open one first.
  void _cancelOnServer(String visitId) {
    _visitSync.visitOnScreen = null;
    unawaited(
      _visits.cancelVisit(visitId).then<void>(
            (_) {},
            onError: (Object e) => debugPrint('Visit not cancelled: $e'),
          ),
    );
  }

  /// Runs at every end of a recording, also when the page is left.
  void _clearVoiceTimers() {
    KeepAwake.off();
    unawaited(_hearing?.cancel());
    _hearing = null;
    unawaited(_recorderState?.cancel());
    _recorderState = null;
    _voiceTickTimer?.cancel();
    _voiceTickTimer = null;
  }

  void _startVoiceTimers() {
    _clearVoiceTimers();
    KeepAwake.on();
    _loudness.clear();
    _hearing = _audioRecorder
        .onAmplitudeChanged(VoiceWave.beat)
        .listen((heard) => _loudness.hear(heard.current), onError: (_) {});
    _recorderState = _audioRecorder
        .onStateChanged()
        .listen(_recorderChanged, onError: (_) {});
    _recorded.start(DateTime.now());
    _elapsed = Duration.zero;
    _voiceTickTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (!mounted || !_recording) return;
      final elapsed = _recorded.at(DateTime.now());
      if (elapsed.inSeconds != _elapsed.inSeconds) {
        setState(() => _elapsed = elapsed);
      }
      if (elapsed >= _maxVoice) {
        unawaited(_stopVoiceRecording(upload: true, autoStopped: true));
      }
    });
  }

  /// A call or another app can take the microphone. The recorder goes on by
  /// itself when it gets it back, and until then no time is counted.
  void _recorderChanged(RecordState state) {
    if (!mounted || !_recording || _stoppingVoice) return;
    final now = DateTime.now();
    switch (state) {
      case RecordState.pause:
        setState(() {
          _recorded.hold(now);
          _voicePaused = true;
        });
      case RecordState.record:
        if (!_voicePaused) return;
        setState(() {
          _recorded.goOn(now);
          _voicePaused = false;
        });
      case RecordState.stop:
        // Ended by the phone. What was said until then is kept.
        unawaited(_stopVoiceRecording(upload: true));
    }
  }

  Future<void> _continueVoice() async {
    try {
      await _audioRecorder.resume();
      // Some phones do not say that it goes on.
      if (await _audioRecorder.isRecording()) {
        _recorderChanged(RecordState.record);
      }
    } catch (e) {
      if (!mounted) return;
      showShineToast(
        context,
        context.l10n.recordingNotStarted(formatApiError(e)),
        isError: true,
      );
    }
  }

  /// The name and place, from what is already on the phone when possible.
  Future<bool> _loadPlace() async {
    final saved = ref.read(farmProvider(widget.farmId)).data;
    if (saved != null) {
      _place = (name: saved.name, lat: saved.latitude, lng: saved.longitude);
      return true;
    }
    try {
      final farm =
          await ref.read(farmRepositoryProvider).getFarmById(widget.farmId);
      if (!mounted) return false;
      if (farm == null) {
        setState(() => _error = context.l10n.farmNotFound);
        return false;
      }
      _place = (name: farm.name, lat: farm.latitude, lng: farm.longitude);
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
      if (!mounted) return false;
      if (brief == null) {
        setState(() => _error = context.l10n.noInternetFarmNotCached);
        return false;
      }
      _place = (name: brief.name, lat: brief.latitude, lng: brief.longitude);
    }
    return true;
  }

  Future<void> _startVisit() async {
    final user = _user;
    if (user == null || _starting) return;
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      if (!await _loadPlace() || !mounted) return;
      final position = ref.read(locationProvider).position;
      final lat = position?.latitude ?? _place!.lat;
      final lng = position?.longitude ?? _place!.lng;
      try {
        await _startOnline(user, lat, lng);
      } catch (e) {
        if (!isNetworkError(e)) rethrow;
        if (!mounted) return;
        await _beginOfflineVisit(latitude: lat, longitude: lng);
      }
      if (_form != null) await _restoreAnswers();
    } catch (e) {
      if (mounted) setState(() => _error = formatApiError(e));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _startOnline(User user, double lat, double lng) async {
    // The visit is open and only its questions did not arrive.
    if (_visit != null) {
      _form = await _visits.getVisitFormContext(_visit!.id);
      return;
    }
    if (!await _visitSync.releaseOpenVisit(user.id)) {
      // A saved visit is still being sent. Send it first; if it cannot go
      // yet, keep this one on the phone rather than throw either away.
      if (!mounted) return;
      await ref.read(visitSyncCoordinatorProvider).syncNow();
      if (!await _visitSync.releaseOpenVisit(user.id)) {
        if (mounted) await _beginOfflineVisit(latitude: lat, longitude: lng);
        return;
      }
    }
    if (!mounted) return;
    final visit = await _visits.startVisit(
      farmId: widget.farmId,
      farmName: _place!.name,
      executiveId: user.id,
      executiveName: user.name,
      latitude: lat,
      longitude: lng,
      actionKey: _actionKey,
    );
    if (!mounted) {
      // They went back while it was starting.
      _cancelOnServer(visit.id);
      return;
    }
    _visit = visit;
    _visitSync.visitOnScreen = visit.id;
    _form = await _visits.getVisitFormContext(visit.id);
    _offlineMode = false;
  }

  /// Starts a local-only visit using the cached form template.
  Future<bool> _beginOfflineVisit({
    required double latitude,
    required double longitude,
  }) async {
    final template = await VisitFormCache.instance.loadTemplate();
    if (!mounted) return false;
    if (template == null) {
      setState(() => _error = context.l10n.noInternetNoFormCached);
      return false;
    }

    final user = _user!;
    final localId = 'local-$_actionKey';
    final now = DateTime.now();
    _offlineMode = true;
    _visit = Visit(
      id: localId,
      farmId: widget.farmId,
      farmName: _place!.name,
      executiveId: user.id,
      executiveName: user.name,
      startedAt: now,
      status: VisitStatus.ongoing,
      latitude: latitude,
      longitude: longitude,
      syncStatus: SyncStatus.pendingSync,
    );
    _form = VisitFormContext(
      template: template,
      prefill: VisitFormPrefill(
        executiveName: user.name,
        visitDate: dayToApi(now),
        checkinTime: now,
      ),
    );
    return true;
  }

  /// Brings back answers from a visit to this farm that was cut short.
  Future<void> _restoreAnswers() async {
    final keys = {
      for (final q in _form!.template.inputQuestions) q.questionKey,
    };
    final earlier = await _draft?.load() ?? const {};
    if (!mounted) return;
    if (_answers.isNotEmpty) return _scheduleSave();
    final known = {
      for (final e in earlier.entries)
        if (keys.contains(e.key)) e.key: e.value,
    };
    if (known.isEmpty) return;
    _answers = known;
    _scheduleSave();
    showShineToast(context, context.l10n.earlierAnswersBack);
  }

  void _onAnswersChanged(FormAnswersMap answers) {
    setState(() {
      _answers = answers;
      if (_fieldErrors.isNotEmpty) {
        final left = DynamicVisitForm.validateRequired(
          context,
          _form!.template,
          answers,
        );
        _fieldErrors = {
          for (final e in _fieldErrors.entries)
            if (left.containsKey(e.key)) e.key: left[e.key]!,
        };
      }
    });
    _scheduleSave();
  }

  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 800), _saveProgress);
  }

  Future<void> _saveProgress() async {
    final visit = _visit;
    final form = _form;
    if (visit == null || form == null || _done) return;
    unawaited(_draft?.save(_answers));
    if (_offlineMode) return;
    final entries = DynamicVisitForm.toFormAnswers(form.template, _answers);
    if (entries.isEmpty) return;
    try {
      await _visits.saveVisitForm(visitId: visit.id, formAnswers: entries);
    } catch (e) {
      debugPrint('Autosave visit form failed: $e');
    }
  }

  /// Every required answer is there. If not, shows the first one missing.
  bool _checkAnswers() {
    final errors = DynamicVisitForm.validateRequired(
      context,
      _form!.template,
      _answers,
    );
    setState(() => _fieldErrors = errors);
    if (errors.isEmpty) return true;
    _showQuestion(errors.keys.first);
    return false;
  }

  void _showQuestion(String key) {
    if (_step != 0) _goToStep(0, animate: false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _questionKeys[key]?.currentContext;
      if (mounted && target != null) scrollToAnswer(target);
    });
  }

  RecordConfig get _voiceRecordConfig {
    if (kIsWeb) {
      return const RecordConfig(encoder: AudioEncoder.wav);
    }
    return const RecordConfig(
      // Left alone it stops for good at the first sound of a message.
      audioInterruption: AudioInterruptionMode.pauseResume,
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
        showShineToast(
          context,
          context.l10n.microphonePermissionRequired,
          isError: true,
          action: (context.l10n.settings, openAppSettings),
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
        _voicePaused = false;
        _voicePath = path;
        _voice = null;
        _uploadedVoiceUrl = null; // The new note replaces the old one.
        _elapsed = Duration.zero;
      });
      _startVoiceTimers();
    } catch (e) {
      if (!mounted) return;
      showShineToast(
          context, context.l10n.recordingNotStarted(formatApiError(e)),
          isError: true);
    }
  }

  Future<void> _stopVoiceRecording({
    required bool upload,
    bool autoStopped = false,
  }) async {
    if (!_recording || _stoppingVoice) return;
    _stoppingVoice = true;
    final counted = _recorded.at(DateTime.now());
    final recordedFor = counted > _maxVoice ? _maxVoice : counted;
    _clearVoiceTimers();
    try {
      // No path when the phone had ended it already. The file is still there.
      final path =
          await _audioRecorder.stop() ?? (kIsWeb ? null : _voicePath);
      if (!mounted) return;
      setState(() {
        _recording = false;
        _voicePaused = false;
        _voicePath = path;
        _voice = path == null || path.isEmpty ? null : recordedFor;
        _elapsed = Duration.zero;
      });
      if (autoStopped && mounted) {
        showShineToast(context, context.l10n.voiceNoteAutoSaved);
      }
      if (upload && path != null && path.isNotEmpty && _visit != null) {
        await _uploadVoiceNote(
          path,
          durationSeconds: recordedFor.inSeconds.clamp(1, _maxVoice.inSeconds),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _recording = false;
        _voicePaused = false;
        _elapsed = Duration.zero;
      });
      showShineToast(
          context, context.l10n.recordingNotStopped(formatApiError(e)),
          isError: true);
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
        showShineToast(context, context.l10n.voiceSavedLocallyWillUpload);
        return;
      }
      showShineToast(
        context,
        context.l10n.voiceNotUploaded(formatApiError(e)),
        isError: true,
      );
    }
  }

  Future<void> _pickPhoto() async {
    final image = await PhotoPicker.pick(context);
    if (image != null && mounted) setState(() => _photos.add(image));
  }

  void _removePhoto(int index) {
    final photo = _photos[index];
    setState(() => _photos.removeAt(index));
    showShineToast(
      context,
      context.l10n.photoRemoved,
      onUndo: () {
        if (!mounted || _photos.length >= maxVisitPhotos) return;
        setState(() => _photos.insert(index.clamp(0, _photos.length), photo));
      },
    );
  }

  void _goToStep(int step, {bool animate = true}) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = step;
      _error = null;
    });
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

  Future<void> _toReview() async {
    if (_recording) await _stopVoiceRecording(upload: true);
    if (mounted) _goToStep(2);
  }

  Future<void> _submit() async {
    final visit = _visit;
    if (visit == null || _sending || !_checkAnswers()) return;

    setState(() {
      _sending = true;
      _error = null;
    });
    _saveDebounce?.cancel();

    try {
      final position = ref.read(locationProvider).position;
      final checkoutLat = position?.latitude ?? visit.latitude ?? _place!.lat;
      final checkoutLng = position?.longitude ?? visit.longitude ?? _place!.lng;
      final formAnswers =
          DynamicVisitForm.toFormAnswers(_form!.template, _answers);
      final actionPlan = _answers['action_plan']?.toString();
      final photoPaths = _photos.map((photo) => photo.path).toList();
      final voicePath = _uploadedVoiceUrl ?? _voicePath;

      Future<void> keepForLater({String? serverVisitId}) =>
          _enqueuePendingVisit(
            checkoutLat: checkoutLat,
            checkoutLng: checkoutLng,
            formAnswers: formAnswers,
            photoPaths: photoPaths,
            voiceNotePath: voicePath,
            textNote: actionPlan,
            serverVisitId: serverVisitId,
          );

      if (_offlineMode) return await keepForLater();

      try {
        await _visits.submitVisit(
          visitId: visit.id,
          photos: photoPaths,
          checkoutLat: checkoutLat,
          checkoutLng: checkoutLng,
          voiceNotePath: voicePath,
          textNote: actionPlan,
          formAnswers: formAnswers,
        );
      } catch (e) {
        if (!isNetworkError(e)) rethrow;
        // Dropped mid-send. Keep the server's visit id so sync resumes there.
        return await keepForLater(serverVisitId: visit.id);
      }

      _done = true;
      await _draft?.clear();
      if (!mounted) return;
      bumpAppRefresh(ref);
      unawaited(ref.read(authProvider.notifier).refreshUser());
      unawaited(HapticFeedback.mediumImpact());
      showShineToast(context, context.l10n.visitSubmittedSuccessfully);
      context.pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = formatApiError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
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
    _done = true;
    await _draft?.clear();

    if (!mounted) return;
    bumpAppRefresh(ref);
    // Kick sync in case connectivity already recovered.
    unawaited(ref.read(visitSyncCoordinatorProvider).syncNow());

    showShineToast(context, context.l10n.visitSavedOfflineSyncLater);
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final form = _starting ? null : _form;
    final names = [l10n.reportLabel, l10n.photosAndVoice, l10n.reviewVisit];
    for (final q in _form?.template.inputQuestions ?? const <FormQuestion>[]) {
      _questionKeys.putIfAbsent(q.questionKey, GlobalKey.new);
    }
    return PopScope(
      canPop: _visit == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: Scaffold(
        bottomNavigationBar: form == null
            ? null
            : switch (_step) {
                0 => StepAction(
                    label: l10n.continueToMedia,
                    missing: _fieldErrors.length,
                    onPressed: () {
                      if (_checkAnswers()) _goToStep(1);
                    },
                  ),
                1 => StepAction(
                    label: l10n.reviewAndSubmit,
                    onPressed: _toReview,
                  ),
                _ => StepAction(
                    label: l10n.submitVisit,
                    busy: _sending,
                    onPressed: _submit,
                  ),
              },
        body: AppBackground(
          header: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PageHeader(
                leading: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                title: _place?.name ??
                    ref.watch(farmProvider(widget.farmId)).data?.name ??
                    l10n.farmVisit,
                subtitle: form != null
                    ? l10n.stepOf(_step + 1, names.length, names[_step])
                    : _error == null
                        ? l10n.startingVisit
                        : null,
              ),
              if (form != null) StepProgress(step: _step, count: names.length),
            ],
          ),
          child: form == null
              ? _error == null
                  ? const ReportSkeleton()
                  : ShineEmptyState.error(
                      context: context,
                      message: _error!,
                      onRetry: _startVisit,
                    )
              : Column(
                  children: [
                    if (_offlineMode)
                      _notice(
                        FriendlyErrorBanner(
                          message: l10n.offlineAnswersStayOnDevice,
                          icon: Icons.cloud_off_rounded,
                          isError: false,
                        ),
                      ),
                    if (_error != null)
                      _notice(
                        FriendlyErrorBanner(
                          message: _error!,
                          icon: Icons.error_outline_rounded,
                          onRetry: _submit,
                        ),
                      ),
                    Expanded(
                      child: PageView(
                        controller: _pages,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          ReportStep(
                            form: form,
                            answers: _answers,
                            errors: _fieldErrors,
                            questionKeys: _questionKeys,
                            onChanged: _onAnswersChanged,
                          ),
                          MediaStep(
                            photos: _photos,
                            recording: _recording,
                            paused: _voicePaused,
                            elapsed: _elapsed,
                            loudness: _loudness,
                            voice: _voice,
                            voicePath: _voicePath,
                            maxVoice: _maxVoice,
                            onAddPhoto: _pickPhoto,
                            onRemovePhoto: _removePhoto,
                            onToggleVoice: _toggleVoiceRecording,
                            onContinueVoice: _continueVoice,
                          ),
                          ReviewStep(
                            form: form,
                            answers: _answers,
                            photos: _photos,
                            voice: _voice,
                            onQuestion: _showQuestion,
                            onMedia: () => _goToStep(1),
                          ),
                        ],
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

class _LeftVisit {
  const _LeftVisit({
    required this.farmId,
    required this.answers,
    required this.photos,
    required this.voicePath,
    required this.voice,
  });

  final String farmId;
  final FormAnswersMap answers;
  final List<XFile> photos;
  final String? voicePath;
  final Duration? voice;
}
