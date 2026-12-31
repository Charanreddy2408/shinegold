import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';

/// One past visit: when, who, how long, and what they wrote. Opens the report.
class VisitLogRow extends StatelessWidget {
  const VisitLogRow({super.key, required this.log, required this.onTap});

  final VisitLog log;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final note = log.report?.trim() ?? '';
    final by = [
      log.visitedBy.trim(),
      durationText(context, log.durationMinutes).replaceAll(' ', '\u00A0'),
    ].where((s) => s.isNotEmpty).join(' · ');
    final hasVoice = (log.voiceNoteUrl ?? '').trim().isNotEmpty;

    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shortDay(context, log.date), style: text.titleMedium),
                    if (by.isNotEmpty) Text(by, style: text.bodyMedium),
                    if (note.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        note,
                        style: text.bodyMedium?.copyWith(color: AppColors.ink),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (log.photoUrls.isNotEmpty || hasVoice) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.md,
                        children: [
                          if (log.photoUrls.isNotEmpty)
                            _Attachment(
                              icon: Icons.photo_outlined,
                              label: l10n.photosCountLabel(
                                log.photoUrls.length,
                              ),
                            ),
                          if (hasVoice)
                            _Attachment(
                              icon: Icons.mic_none_rounded,
                              label: l10n.voiceNote,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Attachment extends StatelessWidget {
  const _Attachment({required this.icon, required this.label});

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
