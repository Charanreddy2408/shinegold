import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/trouble.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/app_health.dart';
import '../../shared/providers/app_remote_config_provider.dart';
import '../../shared/utils/contact_launcher.dart';
import '../../shared/utils/date_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/sky_field.dart';
import '../../shared/widgets/weather_art.dart';

/// Nothing in the app can work: it is closed for a while, or too old. Says
/// which, what becomes of saved work, and the one thing to do.
class ClosedPage extends ConsumerWidget {
  const ClosedPage(this.trouble, {super.key});

  final Trouble trouble;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final config = ref.watch(appRemoteConfigProvider);
    final checking = ref.watch(appHealthProvider.select((h) => h.checking));
    final old = trouble == Trouble.outdated;
    final until = config.maintenance?.until;
    final url = Uri.tryParse(config.updateUrl ?? '');
    final office = config.officeMobile;

    return Material(
      child: SkyField(
        child: OnSky(
          child: Builder(
            builder: (context) {
              final text = Theme.of(context).textTheme;
              return SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(AppSpacing.xxl),
                              child: Column(
                                spacing: AppSpacing.lg,
                                children: [
                                  WeatherArt(
                                    old ? Weather.clear : Weather.digging,
                                    icon: old
                                        ? Icons.system_update_rounded
                                        : null,
                                    height: 184,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Semantics(
                                    header: true,
                                    child: BalancedText(
                                      old
                                          ? l10n.updateTitle
                                          : l10n.maintenanceTitle,
                                      textAlign: TextAlign.center,
                                      style: text.headlineMedium,
                                    ),
                                  ),
                                  BalancedText(
                                    old
                                        ? '${l10n.updateHelp}'
                                            '${url == null || !url.hasScheme ? ' ${l10n.updateAskOffice}' : ''}'
                                        : l10n.maintenanceHelp,
                                    textAlign: TextAlign.center,
                                    style: text.bodyLarge,
                                  ),
                                  if (!old && until != null)
                                    Text(
                                      l10n.maintenanceUntil(clockTime(until)),
                                      textAlign: TextAlign.center,
                                      style: text.titleMedium,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            spacing: AppSpacing.sm,
                            children: [
                              if (old && url != null && url.hasScheme)
                                ShinePrimaryButton(
                                  label: l10n.updateNow,
                                  icon: Icons.download_rounded,
                                  onPressed: () => unawaited(
                                    launchUrl(
                                      url,
                                      mode: LaunchMode.externalApplication,
                                    ),
                                  ),
                                )
                              else
                                ShinePrimaryButton(
                                  label: l10n.refreshStatus,
                                  isLoading: checking,
                                  onPressed: ref
                                      .read(appHealthProvider.notifier)
                                      .check,
                                ),
                              if (office != null)
                                ShineSecondaryButton(
                                  label: l10n.shineGoldOffice,
                                  icon: Icons.call_rounded,
                                  onPressed: () =>
                                      unawaited(ContactLauncher.call(office)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
