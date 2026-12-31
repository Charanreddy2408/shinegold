import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../data/models/enums.dart';
import '../../../../data/models/farm.dart';
import '../../../../data/models/pending_visit.dart';
import '../../../../data/models/visit.dart';
import '../../../../shared/utils/date_text.dart';
import '../../../../shared/utils/l10n_ext.dart';
import '../../../../shared/widgets/animated_loading.dart';
import '../../../../shared/widgets/farm_mark.dart';
import '../../../../shared/widgets/farm_row.dart';
import '../../../../shared/widgets/status_chip.dart';

/// Newest day first, and the newest visit first in each day.
List<List<Visit>> visitsByDay(List<Visit> visits) {
  final sorted = [...visits]
    ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  final days = <List<Visit>>[];
  for (final visit in sorted) {
    final same = days.isNotEmpty &&
        DateUtils.isSameDay(
          days.last.first.startedAt.toLocal(),
          visit.startedAt.toLocal(),
        );
    same ? days.last.add(visit) : days.add([visit]);
  }
  return days;
}

String _clock(BuildContext context, DateTime time) =>
    DateFormat.jm(Localizations.localeOf(context).toLanguageTag())
        .format(time.toLocal());

/// One of the person's own visits: which farm, when, and what was left there.
class MyVisitRow extends StatelessWidget {
  const MyVisitRow({
    super.key,
    required this.visit,
    required this.onTap,
    this.farm,
    this.onTouch,
  });

  final Visit visit;

  /// The farm when we have it, for its land shape or photo.
  final Farm? farm;
  final VoidCallback onTap;
  final VoidCallback? onTouch;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final note = visit.textNote?.trim() ?? '';
    final spent =
        durationText(context, visit.durationMinutes).replaceAll(' ', '\u00A0');
    final photos = visit.photoCount;
    return Listener(
      onPointerDown: onTouch == null ? null : (_) => onTouch!(),
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: _RowShape(
            farmId: visit.farmId,
            farmName: visit.farmName,
            farm: farm,
            children: [
              Text(
                [
                  _clock(context, visit.startedAt),
                  if (spent.isNotEmpty) spent,
                ].join(' · '),
                style: text.bodyMedium,
              ),
              if (note.isNotEmpty)
                Text(
                  note,
                  style: text.bodyMedium?.copyWith(color: AppColors.ink),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              // Finished is the usual case, so only the others are named.
              if (visit.status != VisitStatus.completed)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: StatusChip(status: visit.status),
                )
              else if (photos > 0 || visit.hasVoiceNote)
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    if (photos > 0)
                      _Left(
                        icon: Icons.photo_outlined,
                        label: l10n.photoCount(photos),
                      ),
                    if (visit.hasVoiceNote)
                      _Left(
                        icon: Icons.mic_none_rounded,
                        label: l10n.voiceNote,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A finished visit that is still only on this phone.
class WaitingVisitRow extends StatelessWidget {
  const WaitingVisitRow({super.key, required this.visit, this.farm});

  final PendingVisit visit;
  final Farm? farm;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final failed = visit.lastError?.trim() ?? '';
    return MergeSemantics(
      child: _RowShape(
        farmId: visit.farmId,
        farmName: visit.farmName,
        farm: farm,
        children: [
          Text(
            '${dayName(context, visit.checkinAt)} · '
            '${_clock(context, visit.checkinAt)}',
            style: text.bodyMedium,
          ),
          if (failed.isNotEmpty)
            Text(
              failed,
              style: text.bodyMedium?.copyWith(color: AppColors.error),
            ),
        ],
      ),
    );
  }
}

class _RowShape extends StatelessWidget {
  const _RowShape({
    required this.farmId,
    required this.farmName,
    required this.farm,
    required this.children,
  });

  final String farmId;
  final String farmName;
  final Farm? farm;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FarmMark(
              farmId: farmId,
              name: farmName,
              boundary: farm?.boundary ?? const [],
              photoUrl: farm?.photoUrls.firstOrNull,
              size: 48,
              // The same farm can be listed many times.
              hero: false,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    farmName,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  ...children,
                ],
              ),
            ),
          ],
        ),
      );
}

class _Left extends StatelessWidget {
  const _Left({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      );
}

/// Same shape as a day of visits.
class MyVisitsSkeleton extends StatelessWidget {
  const MyVisitsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ShineShimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final rows in const [2, 3]) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xxl,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: SkeletonLine(style: text.titleLarge, width: 96),
            ),
            RowGroup(
              children: [
                for (var i = 0; i < rows; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        const SkeletonBone(
                          height: 48,
                          width: 48,
                          radius: AppSpacing.radiusMd,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonLine(style: text.titleMedium, width: 152),
                            SkeletonLine(style: text.bodyMedium, width: 112),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
