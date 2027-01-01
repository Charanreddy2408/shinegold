import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/network/trouble.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/app_health.dart';
import '../../shared/providers/app_remote_config_provider.dart';
import '../../shared/services/offline_visit_store.dart';
import '../../shared/services/problem_log.dart';
import '../../shared/utils/contact_launcher.dart';
import '../../shared/utils/date_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/setting_row.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/weather_art.dart';
import 'health_frame.dart';

/// Is it my phone, or is it Shine Gold? The answer first, then the facts
/// behind it, then what went wrong lately, ready to send to the office.
class StatusScreen extends ConsumerStatefulWidget {
  const StatusScreen({super.key});

  @override
  ConsumerState<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends ConsumerState<StatusScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(ProblemLog.instance.load());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      HealthFrame.quiet.value = true;
      unawaited(ref.read(appHealthProvider.notifier).check());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance
        .addPostFrameCallback((_) => HealthFrame.quiet.value = false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final health = ref.watch(appHealthProvider);
    final config = ref.watch(appRemoteConfigProvider);
    final (weather, title, help) = switch (health.trouble) {
      Trouble.offline => (
          Weather.cloudy,
          l10n.statusOffline,
          l10n.statusOfflineHelp,
        ),
      null => (Weather.clear, l10n.statusGood, l10n.statusGoodHelp),
      _ => (Weather.storm, l10n.statusServer, l10n.statusServerHelp),
    };
    final office = config.officeMobile;
    final took = health.took, answered = health.lastAnswer;
    final version = AppConfig.version;

    return Scaffold(
      body: AppBackground.hero(
        header: PageHeader(
          title: l10n.statusTitle,
          leading: BackButton(
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(AppRoutes.welcome),
          ),
        ),
        onRefresh: ref.read(appHealthProvider.notifier).check,
        hero: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Builder(
            builder: (context) {
              final text = Theme.of(context).textTheme;
              return Column(
                spacing: AppSpacing.sm,
                children: [
                  WeatherArt(weather, height: 152),
                  const SizedBox(height: AppSpacing.xs),
                  Semantics(
                    liveRegion: true,
                    child: SizedBox(
                      width: double.infinity,
                      child: BalancedText(
                        title,
                        textAlign: TextAlign.center,
                        style: text.headlineMedium,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: BalancedText(
                      help,
                      textAlign: TextAlign.center,
                      style: text.bodyLarge,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        sheet: [
          RowGroup(
            indent: SettingRow.indent,
            children: [
              SettingRow(
                icon: Icons.signal_cellular_alt_rounded,
                color: AppColors.chart3,
                title: l10n.statusSignal,
                value: health.trouble == Trouble.offline
                    ? l10n.statusSignalOff
                    : l10n.statusSignalOn,
              ),
              SettingRow(
                icon: health.trouble == null
                    ? Icons.cloud_done_rounded
                    : Icons.thunderstorm_rounded,
                color: health.trouble == null
                    ? AppColors.chart1
                    : AppColors.chart4,
                title: l10n.statusAnswers,
                value: health.trouble != null
                    ? (answered == null
                        ? l10n.statusServer
                        : l10n.statusLastAnswer(clockTime(answered)))
                    : took == null
                        ? l10n.statusNotAsked
                        : l10n.statusAnsweredIn(
                            // Never "0.0 seconds".
                            NumberFormat('0.0')
                                .format(max(took.inMilliseconds / 1000, 0.1)),
                          ),
              ),
              ValueListenableBuilder(
                valueListenable: OfflineVisitStore.instance.pendingCount,
                builder: (context, waiting, _) => SettingRow(
                  icon: Icons.outbox_rounded,
                  color: AppColors.chart2,
                  title: l10n.statusWaiting,
                  value: waiting == 0
                      ? l10n.statusNothingWaiting
                      : l10n.visitsWaitingToSend(waiting),
                ),
              ),
              SettingRow(
                icon: Icons.verified_rounded,
                color: AppColors.chart5,
                title: l10n.statusVersion,
                value: config.hasUpdate
                    ? l10n.statusOld(version)
                    : config.latestVersion == null
                        ? version
                        : l10n.statusLatest(version),
                onTap: switch (Uri.tryParse(config.updateUrl ?? '')) {
                  final Uri url when config.hasUpdate && url.hasScheme => () =>
                      unawaited(
                        launchUrl(url, mode: LaunchMode.externalApplication),
                      ),
                  _ => null,
                },
              ),
              if (office != null)
                SettingRow(
                  icon: Icons.call_rounded,
                  color: AppColors.chart6,
                  title: l10n.shineGoldOffice,
                  value: office,
                  onTap: () => ContactLauncher.callOrSnack(context, office),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              0,
            ),
            child: ShineSecondaryButton(
              label: l10n.refreshStatus,
              icon: Icons.refresh_rounded,
              isLoading: health.checking,
              onPressed: ref.read(appHealthProvider.notifier).check,
            ),
          ),
          const _RecentProblems(),
        ],
      ),
    );
  }
}

class _RecentProblems extends StatelessWidget {
  const _RecentProblems();

  /// In English for whoever reads it at the office.
  static String _report(List<Problem> problems) => [
        'Shine Gold ${AppConfig.version}',
        for (final p in problems)
          '${p.at.toIso8601String().substring(0, 19)}  ${p.what}  ${p.where}',
      ].join('\n');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ValueListenableBuilder(
      valueListenable: ProblemLog.instance,
      builder: (context, problems, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: l10n.recentProblems),
          RowGroup(
            indent: SettingRow.indent,
            children: [
              if (problems.isEmpty)
                SettingRow(
                  icon: Icons.check_rounded,
                  title: l10n.noProblems,
                )
              else
                for (final problem in problems.take(5))
                  SettingRow(
                    icon: problem.isOurs
                        ? Icons.thunderstorm_rounded
                        : Icons.extension_off_rounded,
                    color: AppColors.chart4,
                    title:
                        problem.isOurs ? l10n.problemServer : l10n.problemApp,
                    value: '${dayName(context, problem.at)}, '
                        '${clockTime(problem.at)}',
                  ),
              if (problems.isNotEmpty)
                SettingRow(
                  icon: Icons.ios_share_rounded,
                  color: AppColors.chart1,
                  title: l10n.sendToOffice,
                  value: l10n.sendToOfficeHelp,
                  onTap: () => unawaited(Share.share(_report(problems))),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
