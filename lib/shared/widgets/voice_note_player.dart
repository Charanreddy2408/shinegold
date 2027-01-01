import 'dart:async';
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import '../utils/media_url.dart';
import '../utils/voice_audio_cache.dart';
import 'icon_swap.dart';
import 'shine_card.dart';
import 'sun_loader.dart';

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

class VoiceNotePlayer extends StatefulWidget {
  const VoiceNotePlayer({
    super.key,
    required this.url,
    this.resolveUrl,
  }) : isOnPhone = false;

  /// A note recorded just now, before it is sent.
  const VoiceNotePlayer.recorded({super.key, required String path})
      : url = path,
        isOnPhone = true,
        resolveUrl = null;

  /// A link, or a path on this phone when [isOnPhone].
  final String url;
  final bool isOnPhone;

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
  Duration _position = Duration.zero;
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
      setState(() {
        _playing = false;
        _position = Duration.zero;
      });
    }));

    _subs.add(_player.onPositionChanged.listen((position) {
      if (!mounted) return;
      setState(() => _position = position);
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

  String _clock(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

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

      if (widget.isOnPhone) {
        await _player.play(
          kIsWeb ? UrlSource(widget.url) : DeviceFileSource(widget.url),
          volume: 1.0,
          mode: PlayerMode.mediaPlayer,
        );
        played = true;
      }

      if (!played && !kIsWeb) {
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
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final total = _duration ?? Duration.zero;
    final known = total.inSeconds > 0;
    final started = _playing || _position > Duration.zero;
    return ShineCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          IconButton.filled(
            tooltip: _playing ? l10n.pauseVoiceNote : l10n.playVoiceNote,
            onPressed: _loading ? null : _togglePlayback,
            icon: _loading
                ? const IconSwap(child: SunLoader())
                : IconSwap.icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: _error != null
                ? Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: text.bodyMedium?.copyWith(color: AppColors.error),
                    ),
                  )
                : !known
                    ? Text(l10n.tapPlayToListen, style: text.bodyMedium)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            started
                                ? '${_clock(_position)} / ${_clock(total)}'
                                : _clock(total),
                            style: text.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          ExcludeSemantics(
                            child: LinearProgressIndicator(
                              value: (_position.inMilliseconds /
                                      total.inMilliseconds)
                                  .clamp(0.0, 1.0),
                              minHeight: AppSpacing.xs,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.xs),
                              color: AppColors.leaf,
                              backgroundColor: AppColors.leafSoft,
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
