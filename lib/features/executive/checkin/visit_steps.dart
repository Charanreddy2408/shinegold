import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/visit_form.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/photo_grid.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/step_form.dart';
import '../../visits/presentation/widgets/answer_row.dart';
import '../../visits/presentation/widgets/dynamic_visit_form.dart';
import '../../../shared/widgets/voice_note_player.dart';
import 'voice_recorder.dart';
import 'voice_wave.dart';

const maxVisitPhotos = 5;

const _sides = EdgeInsets.symmetric(horizontal: AppSpacing.lg);

class ReportStep extends StatelessWidget {
  const ReportStep({
    super.key,
    required this.form,
    required this.answers,
    required this.errors,
    required this.questionKeys,
    required this.onChanged,
  });

  final VisitFormContext form;
  final FormAnswersMap answers;
  final Map<String, String> errors;

  /// Where each question is, to scroll to it.
  final Map<String, GlobalKey> questionKeys;
  final ValueChanged<FormAnswersMap> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prefill = form.prefill;
    final started = prefill.checkinTime?.toLocal();
    return StepPage(
      children: [
        if (started != null)
          Padding(
            padding: _sides + const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Text(
              [
                l10n.visitStartedAt(clockTime(started)),
                if ((prefill.farmerContactName ?? '').trim().isNotEmpty)
                  prefill.farmerContactName!.trim(),
              ].join(' · '),
            ),
          ),
        Padding(
          padding: _sides,
          child: DynamicVisitForm(
            template: form.template,
            answers: answers,
            fieldErrors: errors,
            questionKeys: questionKeys,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class MediaStep extends StatelessWidget {
  const MediaStep({
    super.key,
    required this.photos,
    required this.recording,
    required this.paused,
    required this.elapsed,
    required this.loudness,
    required this.voice,
    this.voicePath,
    required this.maxVoice,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.onToggleVoice,
    required this.onContinueVoice,
  });

  final List<XFile> photos;
  final bool recording;
  final bool paused;
  final Duration elapsed;
  final Loudness loudness;
  final Duration? voice;

  /// Where the finished note lies, to listen to it before it is sent.
  final String? voicePath;
  final Duration maxVoice;
  final VoidCallback onAddPhoto;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onToggleVoice;
  final VoidCallback onContinueVoice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return StepPage(
      children: [
        Padding(padding: _sides, child: Text(l10n.optionalPhotosVoice)),
        SectionHeader(
          title: l10n.photosLabel,
          trailing: Text(
            '${photos.length}/$maxVisitPhotos',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        PhotoGrid(
          photos: photos,
          max: maxVisitPhotos,
          onAdd: onAddPhoto,
          onRemove: onRemovePhoto,
        ),
        SectionHeader(title: l10n.voiceNote),
        Padding(
          padding: _sides,
          child: VoiceRecorder(
            recording: recording,
            paused: paused,
            elapsed: elapsed,
            loudness: loudness,
            saved: voice,
            max: maxVoice,
            onToggle: onToggleVoice,
            onContinue: onContinueVoice,
          ),
        ),
        if (voice != null && voicePath != null)
          Padding(
            padding: _sides.copyWith(top: AppSpacing.lg),
            child: VoiceNotePlayer.recorded(
              key: ValueKey(voicePath),
              path: voicePath!,
            ),
          ),
      ],
    );
  }
}

/// Everything about to be sent, each part one tap from being changed.
class ReviewStep extends StatelessWidget {
  const ReviewStep({
    super.key,
    required this.form,
    required this.answers,
    required this.photos,
    required this.voice,
    required this.onQuestion,
    required this.onMedia,
  });

  final VisitFormContext form;
  final FormAnswersMap answers;
  final List<XFile> photos;
  final Duration? voice;
  final ValueChanged<String> onQuestion;
  final VoidCallback onMedia;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final given = {
      for (final a in DynamicVisitForm.toFormAnswers(form.template, answers))
        a.questionKey: a,
    };
    return StepPage(
      children: [
        RowGroup(
          indent: AppSpacing.lg,
          children: [
            for (final q in form.template.inputQuestions)
              AnswerRow.given(
                question: q.label,
                template: form.template,
                given: given[q.questionKey] == null
                    ? null
                    : FormAnswerDisplay(
                        questionKey: q.questionKey,
                        questionLabel: q.label,
                        questionType: q.questionType,
                        answer: given[q.questionKey]!.answer,
                        answerJson: given[q.questionKey]!.answerJson,
                      ),
                onTap: () => onQuestion(q.questionKey),
              ),
          ],
        ),
        SectionHeader(
          title: l10n.photosAndVoice,
          trailing: TextButton(onPressed: onMedia, child: Text(l10n.change)),
        ),
        if (photos.isEmpty)
          Padding(padding: _sides, child: Text(l10n.noPhotos))
        else
          SizedBox(
            height: 80,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: _sides,
              itemCount: photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, i) => SizedBox.square(
                dimension: 80,
                child: PhonePhoto(
                  key: ValueKey(photos[i].path),
                  file: photos[i],
                  label: l10n.photoNumber(i + 1, photos.length),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: _sides,
          child: Text(
            voice == null
                ? l10n.noVoiceNote
                : '${l10n.voiceNote} · ${clockText(voice!)}',
          ),
        ),
      ],
    );
  }
}

/// The form is on its way. Same shape as the first questions.
class ReportSkeleton extends StatelessWidget {
  const ReportSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ShineShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: _sides + const EdgeInsets.only(top: AppSpacing.sm),
        children: [
          SkeletonLine(style: text.bodyMedium, width: 200),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: ShineCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLine(style: text.titleMedium, width: 220),
                    for (var j = 0; j < 3; j++)
                      const Padding(
                        padding: EdgeInsets.only(top: AppSpacing.lg),
                        child: SkeletonBone(height: 24, width: 160),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
