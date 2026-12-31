import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/enums.dart';
import '../utils/enum_l10n.dart';
import '../utils/l10n_ext.dart';

/// What a status means, which decides its colour everywhere in the app.
enum ShineTone {
  done(AppColors.leaf, AppColors.leafSoft),
  now(AppColors.ink, AppColors.sun),
  waiting(AppColors.ink, AppColors.sunSoft),
  attention(AppColors.warning, AppColors.warningSoft),
  problem(AppColors.error, AppColors.errorSoft),
  info(AppColors.info, AppColors.infoSoft),
  quiet(AppColors.textSecondary, AppColors.surfaceSunken);

  const ShineTone(this.foreground, this.background);

  final Color foreground;
  final Color background;
}

/// Short status: always a word, with an icon so colour is never alone.
class ShineTag extends StatelessWidget {
  const ShineTag({
    super.key,
    required this.label,
    this.tone = ShineTone.quiet,
    this.icon,
  });

  final String label;
  final ShineTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: tone.background,
        shape: AppTheme.shape(AppSpacing.radiusSm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: tone.foreground),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: tone.foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  /// A [FarmVisitStatus], [VisitStatus] or [ExecutiveStatus].
  final Enum status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const done = Icons.check_circle_rounded;
    const blocked = Icons.block_rounded;
    final (label, tone, icon) = switch (status) {
      FarmVisitStatus.pending => (
          l10n.pending,
          ShineTone.waiting,
          Icons.schedule_rounded,
        ),
      FarmVisitStatus.ongoing || VisitStatus.ongoing => (
          l10n.ongoingLabel,
          ShineTone.now,
          Icons.timelapse_rounded,
        ),
      FarmVisitStatus.visited || VisitStatus.completed => (
          l10n.completedLabel,
          ShineTone.done,
          done,
        ),
      FarmVisitStatus.harvested => (
          l10n.harvestedLabel,
          ShineTone.done,
          Icons.agriculture_rounded,
        ),
      VisitStatus.cancelled => (
          l10n.cancelledLabel,
          ShineTone.quiet,
          Icons.cancel_rounded,
        ),
      ExecutiveStatus.active => (l10n.active, ShineTone.done, done),
      FarmVisitStatus.blocked ||
      ExecutiveStatus.blocked =>
        (l10n.blockedLabel, ShineTone.problem, blocked),
      _ => (status.name, ShineTone.quiet, null),
    };
    return ShineTag(label: label, tone: tone, icon: icon);
  }
}

class HealthBadge extends StatelessWidget {
  const HealthBadge({super.key, required this.status});

  final FarmHealthStatus status;

  @override
  Widget build(BuildContext context) {
    final (tone, icon) = switch (status) {
      FarmHealthStatus.healthy => (ShineTone.done, Icons.eco_rounded),
      FarmHealthStatus.needsWater => (
          ShineTone.attention,
          Icons.water_drop_rounded,
        ),
      FarmHealthStatus.needsAttention => (
          ShineTone.attention,
          Icons.info_rounded,
        ),
      FarmHealthStatus.critical ||
      FarmHealthStatus.urgentVisit =>
        (ShineTone.problem, Icons.warning_rounded),
    };
    return ShineTag(
      label: status.localized(context.l10n),
      tone: tone,
      icon: icon,
    );
  }
}

class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({super.key, required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (tone, icon) = switch (status) {
      SyncStatus.synced => (ShineTone.done, Icons.cloud_done_rounded),
      SyncStatus.pendingSync => (
          ShineTone.waiting,
          Icons.cloud_upload_rounded,
        ),
      SyncStatus.syncFailed => (ShineTone.problem, Icons.cloud_off_rounded),
    };
    return ShineTag(
      label: status.localized(context.l10n),
      tone: tone,
      icon: icon,
    );
  }
}
