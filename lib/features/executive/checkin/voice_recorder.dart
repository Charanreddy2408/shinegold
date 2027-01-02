import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/icon_swap.dart';
import '../../../shared/widgets/press_scale.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import 'voice_wave.dart';

/// `1:05`
String clockText(Duration d) =>
    '${d.inMinutes}:${d.inSeconds.remainder(60).toString().padLeft(2, '0')}';

/// Records one voice note: tap to start, tap to stop, tap again to replace it.
class VoiceRecorder extends StatelessWidget {
  const VoiceRecorder({
    super.key,
    required this.recording,
    this.paused = false,
    required this.elapsed,
    required this.loudness,
    required this.saved,
    required this.max,
    required this.onToggle,
    this.onContinue,
  });

  final bool recording;

  /// Held back by the phone, such as for a call. It says so, because a clock
  /// that runs on over silence loses half the note.
  final bool paused;
  final Duration elapsed;

  /// What the microphone hears, drawn while it records.
  final Loudness loudness;

  /// How long the finished note is. Null when there is none.
  final Duration? saved;
  final Duration max;
  final VoidCallback onToggle;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final nearlyFull = recording && (max - elapsed).inSeconds <= 15;
    return ShineCard(
      child: AnimatedSize(
        duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.quick,
        curve: AppMotion.easeOut,
        alignment: Alignment.topCenter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PressScale(
                  builder: (_, states) => Material(
                    color: recording ? AppColors.error : AppColors.leafSoft,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      statesController: states,
                      onTap: onToggle,
                      child: Tooltip(
                        message:
                            recording ? l10n.stopRecording : l10n.recordAudio,
                        child: SizedBox.square(
                          dimension: 56,
                          child: IconSwap.icon(
                            recording ? Icons.stop_rounded : Icons.mic_rounded,
                            size: 24,
                            color: recording ? Colors.white : AppColors.leaf,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (recording)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            paused ? l10n.recordingPaused : l10n.recordingNow,
                            style: text.titleMedium,
                          ),
                        ),
                      Text(
                        recording
                            ? '${clockText(elapsed)} / ${clockText(max)}'
                            : saved != null
                                ? l10n.voiceSavedLength(clockText(saved!))
                                : l10n.tapToRecordMax(clockText(max)),
                        style: recording
                            ? text.bodyMedium?.copyWith(
                                color: nearlyFull ? AppColors.error : null,
                              )
                            : text.titleMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (recording) ...[
              const SizedBox(height: AppSpacing.sm),
              if (paused) ...[
                Text(l10n.recordingPausedWhy, style: text.bodyMedium),
                const SizedBox(height: AppSpacing.sm),
                ShineSecondaryButton(
                  label: l10n.continueRecording,
                  icon: Icons.mic_rounded,
                  onPressed: onContinue,
                ),
              ] else
                VoiceWave(loudness: loudness),
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(
                value:
                    (elapsed.inMilliseconds / max.inMilliseconds).clamp(0, 1),
                color: nearlyFull ? AppColors.error : AppColors.leaf,
                backgroundColor: AppColors.surfaceSunken,
                borderRadius: BorderRadius.circular(AppSpacing.xs),
                minHeight: AppSpacing.xs,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
