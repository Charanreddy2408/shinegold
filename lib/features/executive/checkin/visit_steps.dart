import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/visit_form.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/ux_components.dart' show showPhotoGallery;
import '../../visits/presentation/widgets/dynamic_visit_form.dart';
import 'voice_recorder.dart';

const maxVisitPhotos = 5;

/// How far along the visit is: one bar for each step.
class VisitProgress extends StatelessWidget {
  const VisitProgress({super.key, required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Row(
            spacing: AppSpacing.xs,
            children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: i <= step ? AppColors.leaf : AppColors.hairline,
                      shape: const StadiumBorder(),
                    ),
                    child: const SizedBox(height: AppSpacing.xs),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// The one button that moves on. It sits in the page's bottom bar, so messages
/// slide in above it and never cover it.
class VisitAction extends StatelessWidget {
  const VisitAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.missing = 0,
  });

  final String label;
  final VoidCallback onPressed;
  final bool busy;

  /// Required answers still to give, once they have been asked for.
  final int missing;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surfaceCard,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (missing > 0)
                      Semantics(
                        liveRegion: true,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Text(
                            context.l10n.answersStillNeeded(missing),
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(color: AppColors.error),
                          ),
                        ),
                      ),
                    ShinePrimaryButton(
                      label: label,
                      isLoading: busy,
                      onPressed: onPressed,
                    ),
                    SlowOperationNotice(active: busy),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// Not a lazy list: a missed question must exist to be scrolled to.
class _Step extends StatelessWidget {
  const _Step({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
}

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
    final locale = Localizations.localeOf(context).toLanguageTag();
    return _Step(
      children: [
        if (started != null)
          Padding(
            padding: _sides + const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Text(
              [
                l10n.visitStartedAt(
                  DateFormat.jm(locale).format(started),
                ),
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
    required this.elapsed,
    required this.voice,
    required this.maxVoice,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.onToggleVoice,
  });

  final List<XFile> photos;
  final bool recording;
  final Duration elapsed;
  final Duration? voice;
  final Duration maxVoice;
  final VoidCallback onAddPhoto;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onToggleVoice;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _Step(
      children: [
        Padding(padding: _sides, child: Text(l10n.optionalPhotosVoice)),
        SectionHeader(
          title: l10n.photosLabel,
          trailing: Text(
            '${photos.length}/$maxVisitPhotos',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        Padding(
          padding: _sides,
          child: GridView.extent(
            maxCrossAxisExtent: 140,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final (i, photo) in photos.indexed)
                VisitPhoto(
                  key: ValueKey(photo.path),
                  file: photo,
                  label: l10n.photoNumber(i + 1, photos.length),
                  onTap: () => showPhotoGallery(
                    context,
                    urls: [for (final p in photos) p.path],
                    initialIndex: i,
                  ),
                  onRemove: () => onRemovePhoto(i),
                ),
              if (photos.length < maxVisitPhotos) _AddPhoto(onTap: onAddPhoto),
            ],
          ),
        ),
        SectionHeader(title: l10n.voiceNote),
        Padding(
          padding: _sides,
          child: VoiceRecorder(
            recording: recording,
            elapsed: elapsed,
            saved: voice,
            max: maxVoice,
            onToggle: onToggleVoice,
          ),
        ),
      ],
    );
  }
}

class _AddPhoto extends StatelessWidget {
  const _AddPhoto({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: Material(
          color: AppColors.leafSoft,
          shape: AppTheme.shape(AppSpacing.radiusMd),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo_rounded, color: AppColors.leaf),
                  const SizedBox(height: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      context.l10n.addPhotoTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(color: AppColors.leaf),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// A photo still on the phone, read once and decoded at the size it is shown.
class VisitPhoto extends StatefulWidget {
  const VisitPhoto({
    super.key,
    required this.file,
    required this.label,
    this.onTap,
    this.onRemove,
  });

  final XFile file;
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  @override
  State<VisitPhoto> createState() => _VisitPhotoState();
}

class _VisitPhotoState extends State<VisitPhoto> {
  late final Future<Uint8List> _bytes = widget.file.readAsBytes();

  @override
  Widget build(BuildContext context) {
    final width = (140 * MediaQuery.devicePixelRatioOf(context)).round();
    const broken = Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        color: AppColors.textMuted,
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: ColoredBox(
            color: AppColors.leafSoft,
            child: FutureBuilder<Uint8List>(
              future: _bytes,
              builder: (_, read) => read.hasError
                  ? broken
                  : !read.hasData
                      ? const SizedBox.shrink()
                      : Image.memory(
                          read.data!,
                          fit: BoxFit.cover,
                          cacheWidth: width,
                          semanticLabel: widget.label,
                          errorBuilder: (_, __, ___) => broken,
                        ),
            ),
          ),
        ),
        if (widget.onTap != null) GestureDetector(onTap: widget.onTap),
        if (widget.onRemove != null)
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: IconButton(
              onPressed: widget.onRemove,
              tooltip: context.l10n.removePhoto,
              icon: const DecoratedBox(
                decoration:
                    BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.xs),
                  child:
                      Icon(Icons.close_rounded, size: 18, color: Colors.white),
                ),
              ),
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
    return _Step(
      children: [
        RowGroup(
          indent: AppSpacing.lg,
          children: [
            for (final q in form.template.inputQuestions)
              _Answer(
                question: q.label,
                answer: given[q.questionKey] == null
                    ? null
                    : FormAnswerDisplay(
                        questionKey: q.questionKey,
                        questionLabel: q.label,
                        questionType: q.questionType,
                        answer: given[q.questionKey]!.answer,
                        answerJson: given[q.questionKey]!.answerJson,
                      ).displayValue(template: form.template),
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
                child: VisitPhoto(
                  key: ValueKey(photos[i].path),
                  file: photos[i],
                  label: l10n.photoNumber(i + 1, photos.length),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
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

class _Answer extends StatelessWidget {
  const _Answer({
    required this.question,
    required this.answer,
    required this.onTap,
  });

  final String question;
  final String? answer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(question, style: text.bodyMedium),
              Text(
                answer ?? context.l10n.notAnswered,
                style: text.titleMedium?.copyWith(
                  color: answer == null ? AppColors.textMuted : null,
                ),
              ),
            ],
          ),
        ),
      ),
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
        padding: _sides,
        children: [
          SkeletonLine(style: text.bodyMedium, width: 200),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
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
