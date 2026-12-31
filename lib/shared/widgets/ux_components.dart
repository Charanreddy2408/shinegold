import 'dart:async';
import 'dart:io' show File, Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../utils/cramped.dart';
import '../utils/enum_l10n.dart';
import '../utils/l10n_ext.dart';
import '../utils/media_url.dart';
import '../utils/voice_audio_cache.dart';
import 'animated_loading.dart';
import 'shine_card.dart';
import 'status_chip.dart';

bool _audioContextReady = false;

Future<void> ensureVoiceAudioContext() async {
  if (_audioContextReady) return;
  if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
    _audioContextReady = true;
    return;
  }

  try {
    if (Platform.isAndroid) {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
    } else {
      // iOS: playback category for listening to visit reports.
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {
              AVAudioSessionOptions.mixWithOthers,
            },
          ),
        ),
      );
    }
    _audioContextReady = true;
  } catch (_) {
    // Leave _audioContextReady false so the next playback attempt retries.
    // Marking it "ready" here previously meant a single transient failure
    // (e.g. the native plugin channel not yet attached at cold start) would
    // permanently skip AVAudioSessionCategory.playback for the whole app
    // session, leaving iOS on its silent-switch-obeying default category —
    // the player would show "playing" with correct duration but no sound.
  }
}

/// A problem or a hint above the content, with one thing to do about it.
class FriendlyErrorBanner extends StatelessWidget {
  const FriendlyErrorBanner({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.wifi_off_rounded,
    this.actionLabel,
    this.isError = true,
  });

  final String message;
  final VoidCallback? onRetry;
  final IconData icon;

  /// What the button says when it is not "Retry".
  final String? actionLabel;

  /// Off for a hint: nothing is broken, so nothing is red.
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final button = onRetry == null
        ? null
        : TextButton(
            onPressed: onRetry,
            child: Text(actionLabel ?? context.l10n.retry),
          );
    final below = button != null && isCramped(context);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: isError ? AppColors.errorSoft : AppColors.infoSoft,
          shape: AppTheme.shape(AppSpacing.radiusMd),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    color: isError ? AppColors.error : AppColors.info,
                    size: 24,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      message,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.ink),
                    ),
                  ),
                  if (!below && button != null) button,
                ],
              ),
              if (below) button,
            ],
          ),
        ),
      ),
    );
  }
}

class CollapsibleSection extends StatelessWidget {
  const CollapsibleSection({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.initiallyExpanded = true,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        collapsedBackgroundColor: AppColors.surfaceCard,
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        collapsedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        leading: Icon(icon, color: AppColors.primary, size: 22),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// How the farm looks today. Four large targets with an icon and a word.
class ConditionSelector extends StatelessWidget {
  const ConditionSelector({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final FarmHealthStatus? selected;
  final ValueChanged<FarmHealthStatus> onSelected;

  static const _options = [
    (FarmHealthStatus.healthy, Icons.eco_rounded, ShineTone.done),
    (FarmHealthStatus.needsWater, Icons.water_drop_rounded, ShineTone.info),
    (FarmHealthStatus.needsAttention, Icons.info_rounded, ShineTone.attention),
    (FarmHealthStatus.critical, Icons.warning_rounded, ShineTone.problem),
  ];

  @override
  Widget build(BuildContext context) {
    // Wrap, not a fixed-ratio grid, so a label that takes two lines makes its
    // tile taller instead of overflowing it.
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - AppSpacing.md) / 2;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final (option, icon, tone) in _options)
              SizedBox(
                width: tileWidth,
                child: Semantics(
                  selected: selected == option,
                  inMutuallyExclusiveGroup: true,
                  child: ShineCard(
                    onTap: () => onSelected(option),
                    color: selected == option
                        ? tone.background
                        : AppColors.surfaceCard,
                    accentColor: selected == option ? tone.foreground : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.lg,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          selected == option
                              ? Icons.check_circle_rounded
                              : icon,
                          size: 32,
                          color: tone.foreground,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          width: double.infinity,
                          child: Text(
                            option.localized(context.l10n),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class VoiceNotePlayer extends StatefulWidget {
  const VoiceNotePlayer({
    super.key,
    required this.url,
    this.resolveUrl,
  });

  final String url;
  /// Optional recovery hook (e.g. mint a fresh signed Supabase URL).
  final Future<String> Function(String url)? resolveUrl;

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  late final AudioPlayer _player;
  bool _playing = false;
  bool _loading = false;
  String? _error;
  Duration? _duration;
  final List<StreamSubscription<dynamic>> _subs = [];

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    unawaited(_initPlayer());
  }

  Future<void> _initPlayer() async {
    await ensureVoiceAudioContext();
    await _player.setPlayerMode(PlayerMode.mediaPlayer);
    await _player.setVolume(1.0);
    await _player.setReleaseMode(ReleaseMode.stop);
    if (!kIsWeb && Platform.isAndroid) {
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: true,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gain,
          ),
        ),
      );
    }

    _subs.add(_player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _playing = state == PlayerState.playing);
    }));

    _subs.add(_player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() => _playing = false);
    }));

    _subs.add(_player.onDurationChanged.listen((duration) {
      if (!mounted) return;
      setState(() => _duration = duration);
    }));
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
    _player.dispose();
    super.dispose();
  }

  String _formatDuration(Duration? d) {
    if (d == null || d.inSeconds <= 0) return '';
    final mins = d.inMinutes;
    final secs = d.inSeconds % 60;
    return '${mins}:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> _togglePlayback() async {
    if (_loading) return;
    if (_playing) {
      await _player.pause();
      if (mounted) setState(() => _playing = false);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await ensureVoiceAudioContext();
      final remote = resolveMediaUrl(widget.url);
      final mimeType = mediaMimeTypeFromUrl(remote);
      await _player.stop();
      await _player.setVolume(1.0);

      Future<void> playRemote(String url) async {
        await _player.play(
          UrlSource(url, mimeType: mimeType),
          volume: 1.0,
          mode: PlayerMode.mediaPlayer,
        );
      }

      Future<void> playBytes(Uint8List bytes) async {
        if (kIsWeb) {
          // Web needs an explicit MIME type; data: URLs beat raw BytesSource.
          final dataUrl =
              Uri.dataFromBytes(bytes, mimeType: mimeType).toString();
          await playRemote(dataUrl);
        } else {
          await _player.play(
            BytesSource(bytes, mimeType: mimeType),
            volume: 1.0,
            mode: PlayerMode.mediaPlayer,
          );
        }
      }

      var played = false;

      if (!kIsWeb) {
        try {
          final localPath = await VoiceAudioCache.ensureLocal(widget.url);
          await _player.play(
            DeviceFileSource(localPath, mimeType: mimeType),
            volume: 1.0,
            mode: PlayerMode.mediaPlayer,
          );
          played = true;
        } catch (_) {}
      }

      if (!played) {
        try {
          await playRemote(remote);
          played = true;
        } catch (_) {}
      }

      if (!played) {
        try {
          final bytes = await VoiceAudioCache.loadBytes(widget.url);
          await playBytes(bytes);
          played = true;
        } catch (_) {}
      }

      if (!played && widget.resolveUrl != null) {
        final resolved = await widget.resolveUrl!(remote);
        await playRemote(resolveMediaUrl(resolved));
        played = true;
      }

      if (!played) {
        throw Exception('Unable to play voice note');
      }

      final duration = await _player.getDuration();
      if (mounted && duration != null) _duration = duration;

      if (!mounted) return;
      setState(() {
        _loading = false;
        _playing = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _playing = false;
        _error = isNetworkError(e)
            ? context.l10n.offlineTapPlayToRetry
            : context.l10n.couldNotLoadVoiceNote;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          IconButton.filled(
            onPressed: _loading ? null : _togglePlayback,
            icon: _loading
                ? const PulseLoader(size: 18, color: AppColors.secondary)
                : Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.secondaryMuted,
              foregroundColor: AppColors.secondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _playing
                      ? context.l10n.playingVoiceNote
                      : context.l10n.recordedVoiceNote,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  _error ??
                      (_playing
                          ? (_duration != null &&
                                  _duration!.inSeconds > 0
                              ? context.l10n.playingWithDuration(
                                  _formatDuration(_duration),
                                )
                              : context.l10n.playingLabel)
                          : _duration != null && _duration!.inSeconds > 0
                              ? context.l10n.durationTapToPlay(
                                  _formatDuration(_duration),
                                )
                              : context.l10n.tapPlayToListen),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: _error != null
                            ? AppColors.error
                            : AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          Icon(
            _error == null
                ? Icons.mic_rounded
                : (_error!.startsWith(context.l10n.youAppearOffline)
                    ? Icons.wifi_off_rounded
                    : Icons.error_outline_rounded),
            color: _error == null ? AppColors.secondary : AppColors.error,
          ),
        ],
      ),
    );
  }
}

/// Opens a fullscreen swipeable photo viewer.
void showPhotoGallery(
  BuildContext context, {
  required List<String> urls,
  int initialIndex = 0,
}) {
  if (urls.isEmpty) return;
  showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.92),
    builder: (ctx) => _PhotoGalleryDialog(
      urls: urls,
      initialIndex: initialIndex.clamp(0, urls.length - 1),
    ),
  );
}

class _PhotoGalleryDialog extends StatefulWidget {
  const _PhotoGalleryDialog({
    required this.urls,
    required this.initialIndex,
  });

  final List<String> urls;
  final int initialIndex;

  @override
  State<_PhotoGalleryDialog> createState() => _PhotoGalleryDialogState();
}

class _PhotoGalleryDialogState extends State<_PhotoGalleryDialog> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: widget.urls.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) {
                final url = resolveMediaUrl(widget.urls[i]);
                final isRemote = isRemoteMediaUrl(url);
                return Center(
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4,
                    child: isRemote || kIsWeb
                        ? CachedNetworkImage(
                            imageUrl: url,
                            fit: BoxFit.contain,
                            placeholder: (_, __) => const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                            errorWidget: (_, __, ___) => const Icon(
                              Icons.broken_image,
                              color: Colors.white54,
                              size: 64,
                            ),
                          )
                        : Image.file(
                            File(url),
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.broken_image,
                              color: Colors.white54,
                              size: 64,
                            ),
                          ),
                  ),
                );
              },
            ),
            Positioned(
              top: 8,
              left: 8,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black45,
                ),
              ),
            ),
            if (widget.urls.length > 1)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Text(
                  '${_index + 1} / ${widget.urls.length}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
