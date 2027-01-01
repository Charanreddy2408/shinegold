import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../shared/providers/app_health.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/setting_row.dart';
import '../../shared/widgets/status_chip.dart';

/// The way to the status page, in everybody's profile.
class StatusRow extends ConsumerWidget {
  const StatusRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trouble =
        ref.watch(appHealthProvider.select((h) => h.trouble != null));
    return SettingRow(
      icon: trouble ? Icons.thunderstorm_rounded : Icons.wb_sunny_rounded,
      tone: trouble ? ShineTone.attention : ShineTone.done,
      title: context.l10n.statusTitle,
      value: context.l10n.statusRow,
      onTap: () => unawaited(context.push(AppRoutes.status)),
    );
  }
}
