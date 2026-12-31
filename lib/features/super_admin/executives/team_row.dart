import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/executive.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/user_avatar.dart';

/// One executive on one line inside a `RowGroup`.
class TeamRow extends StatelessWidget {
  const TeamRow({super.key, required this.executive, required this.onTap});

  final Executive executive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final blocked = executive.status == ExecutiveStatus.blocked;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              UserAvatar(
                name: executive.name,
                photoUrl: executive.profilePhotoUrl,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      executive.name,
                      style: text.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${executive.employeeId} · '
                      '${l10n.assignedFarmsCount(executive.farmsAssigned)}',
                      style: text.bodyMedium,
                    ),
                    if (blocked)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: ShineTag(
                          label: l10n.blockedLabel,
                          tone: ShineTone.problem,
                          icon: Icons.block_rounded,
                        ),
                      ),
                  ],
                ),
              ),
              if (executive.mobile.isNotEmpty)
                IconButton(
                  tooltip: l10n.callPerson(executive.name),
                  icon: const Icon(Icons.call_rounded),
                  onPressed: () => unawaited(
                    ContactLauncher.callOrSnack(context, executive.mobile),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
