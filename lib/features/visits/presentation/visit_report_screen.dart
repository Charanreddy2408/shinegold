import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/visit.dart';
import '../../../data/models/visit_form.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farm_data.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/media_url.dart';
import '../../../shared/utils/visit_report_pdf.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/photo_gallery.dart';
import '../../../shared/widgets/quiet_refresh.dart';
import '../../../shared/widgets/saved_notice.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/voice_note_player.dart';
import 'widgets/answer_row.dart';

/// What happened on one visit: when, who, photos, voice note and answers.
class VisitReportScreen extends ConsumerStatefulWidget {
  const VisitReportScreen({super.key, required this.visitId});

  final String visitId;

  @override
  ConsumerState<VisitReportScreen> createState() => _VisitReportScreenState();
}

class _VisitReportScreenState extends ConsumerState<VisitReportScreen> {
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) preloadVisit(ref, widget.visitId);
    });
  }

  Future<void> _refresh() =>
      ref.read(visitProvider(widget.visitId).notifier).refresh();

  Future<void> _share(Visit visit, VisitFormTemplate? template) async {
    setState(() => _sharing = true);
    try {
      await VisitReportPdf.share(visit: visit, template: template);
    } catch (e) {
      debugPrint('Visit PDF: $e');
      if (mounted) {
        showShineToast(context, context.l10n.pdfNotMade, isError: true);
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(visitProvider(widget.visitId));
    final form = ref.watch(visitFormProvider(widget.visitId));
    final visit = saved.data;
    // Answers are stored as codes, so their words are worth the short wait.
    final loading = saved.isFirstLoad || (visit != null && form.isFirstLoad);

    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          leading: const BackButton(),
          title: visit?.farmName ?? l10n.visitReport,
          subtitle: visit == null
              ? null
              : [
                  dayName(context, visit.startedAt),
                  if (visit.executiveName.isNotEmpty) visit.executiveName,
                ].join(' · '),
        ),
        child: loading
            ? const _ReportSkeleton()
            : visit == null
                ? ShineEmptyState.error(
                    context: context,
                    message: saved.error == null
                        ? l10n.visitReportNotFound
                        : formatApiError(saved.error!),
                    error: saved.error,
                    onRetry: _refresh,
                  )
                : QuietRefresh(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
                      children: [
                        SavedNotice(saved: saved, onRetry: _refresh),
                        ..._content(visit, form.data?.template),
                      ],
                    ),
                  ),
      ),
      bottomNavigationBar: loading || visit == null
          ? null
          : visit.status == VisitStatus.ongoing
              ? _continue(visit)
              : BottomAction(
                  child: ShinePrimaryButton(
                    label: _sharing ? l10n.preparingPdf : l10n.sharePdf,
                    icon: Icons.ios_share_rounded,
                    isLoading: _sharing,
                    onPressed: () =>
                        unawaited(_share(visit, form.data?.template)),
                  ),
                ),
    );
  }

  /// There is nothing to share until the visit is finished, and only the
  /// person who started it can do that.
  Widget? _continue(Visit visit) {
    final me = ref.watch(authProvider).valueOrNull?.user.id;
    if (visit.executiveId != me) return null;
    return BottomAction(
      child: ShinePrimaryButton(
        label: context.l10n.continueVisit,
        icon: Icons.play_arrow_rounded,
        onPressed: () => unawaited(context.push('/checkin/${visit.farmId}')),
      ),
    );
  }

  List<Widget> _content(Visit visit, VisitFormTemplate? template) {
    final l10n = context.l10n;
    final note = visit.textNote?.trim() ?? '';
    final voice = visit.voiceNotePath?.trim() ?? '';
    const sides = EdgeInsets.symmetric(horizontal: AppSpacing.lg);
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          0,
        ),
        child: _Times(visit: visit),
      ),
      if (visit.photos.isNotEmpty) ...[
        SectionHeader(title: l10n.photosCountLabel(visit.photos.length)),
        PhotoStrip(urls: visit.photos),
      ],
      if (voice.isNotEmpty || visit.hasVoiceNote) ...[
        SectionHeader(title: l10n.voiceNote),
        Padding(
          padding: sides,
          child: voice.isEmpty
              ? Text(l10n.voiceNoteRecordedButNotAvailable)
              : VoiceNotePlayer(
                  url: resolveMediaUrl(voice),
                  resolveUrl: (u) =>
                      ref.read(uploadServiceProvider).resolvePlayableUrl(u),
                ),
        ),
      ],
      SectionHeader(title: l10n.reportLabel),
      if (visit.formAnswers.isEmpty && note.isEmpty)
        Padding(padding: sides, child: Text(l10n.noStructuredReportAnswers))
      else
        RowGroup(
          indent: AppSpacing.lg,
          children: [
            for (final a in visit.formAnswers)
              if (a.questionType != FormQuestionType.sectionHeader)
                AnswerRow.given(
                  question: a.questionLabel,
                  given: a,
                  template: template,
                ),
            if (note.isNotEmpty)
              AnswerRow(question: l10n.additionalNotesLabel, answer: note),
          ],
        ),
    ];
  }
}

/// Started, finished and how long it took, side by side to compare at a glance.
class _Times extends StatelessWidget {
  const _Times({required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final spent = durationText(context, visit.durationMinutes);
    final facts = [
      (l10n.startedLabel, clockTime(visit.startedAt)),
      if (visit.endedAt != null)
        (l10n.finishedLabel, clockTime(visit.endedAt!)),
      if (spent.isNotEmpty) (l10n.timeSpentLabel, spent),
    ];
    final stacked = isCramped(context);
    return ShineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          if (visit.status != VisitStatus.completed)
            StatusChip(status: visit.status),
          if (stacked)
            for (final (label, value) in facts)
              MergeSemantics(
                child: Row(
                  children: [
                    Expanded(child: Text(label, style: text.bodyMedium)),
                    const SizedBox(width: AppSpacing.lg),
                    Text(value, style: text.titleMedium),
                  ],
                ),
              )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.lg,
              children: [
                for (final (label, value) in facts)
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: text.bodyMedium),
                          Text(value, style: text.titleMedium),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ReportSkeleton extends StatelessWidget {
  const _ReportSkeleton();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget answer(double width) => Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonLine(style: text.bodyMedium, width: width),
              SkeletonLine(style: text.titleMedium, width: width / 2),
            ],
          ),
        );
    return ShineShimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              0,
            ),
            child: ShineCard(
              child: Row(
                spacing: AppSpacing.lg,
                children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonLine(style: text.bodyMedium, width: 56),
                          SkeletonLine(style: text.titleMedium, width: 72),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xxl,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SkeletonLine(style: text.titleLarge, width: 96),
            ),
          ),
          RowGroup(
            indent: AppSpacing.lg,
            children: [
              for (final w in const [200.0, 168.0, 220.0]) answer(w)
            ],
          ),
        ],
      ),
    );
  }
}
