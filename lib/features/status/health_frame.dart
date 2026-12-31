import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/trouble.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/app_health.dart';
import '../../shared/utils/l10n_ext.dart';
import 'closed_page.dart';

/// Around the whole app: one line at the top while the connection is in
/// trouble, and a full page when nothing can work. The page underneath stays
/// as it was, with whatever was being typed.
class HealthFrame extends ConsumerWidget {
  const HealthFrame({super.key, required this.child});

  /// True on the status page, which says it all itself.
  static final quiet = ValueNotifier(false);

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(appHealthProvider);
    final line = health.isClosed ? null : _Line.of(context, health);
    final media = MediaQuery.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: health.isClosed,
          child: ExcludeSemantics(
            excluding: health.isClosed,
            child: Column(
              children: [
                ValueListenableBuilder(
                  valueListenable: quiet,
                  builder: (_, quiet, __) =>
                      _HealthLine(quiet ? null : line, top: media.padding.top),
                ),
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: quiet,
                    child: child,
                    builder: (_, quiet, child) => MediaQuery(
                      // The line has already kept clear of the camera.
                      data: line == null || quiet
                          ? media
                          : media.removePadding(removeTop: true),
                      child: child!,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (health.isClosed) ClosedPage(health.trouble!),
      ],
    );
  }
}

typedef _LineLook = ({
  String text,
  IconData icon,
  Color ground,
  Color mark,
  bool opens,
});

abstract final class _Line {
  static _LineLook? of(BuildContext context, AppHealth health) {
    final l10n = context.l10n;
    if (health.trouble == Trouble.offline) {
      return (
        text: l10n.statusOffline,
        icon: Icons.cloud_off_rounded,
        ground: AppColors.infoSoft,
        mark: AppColors.info,
        opens: true,
      );
    }
    if (health.trouble == Trouble.server) {
      return (
        text: l10n.statusServer,
        icon: Icons.thunderstorm_rounded,
        ground: AppColors.warningSoft,
        mark: AppColors.warning,
        opens: true,
      );
    }
    if (health.slow) {
      return (
        text: l10n.statusSlow,
        icon: Icons.wb_twilight_rounded,
        ground: AppColors.sunSoft,
        mark: AppColors.warning,
        opens: false,
      );
    }
    if (health.justBack) {
      return (
        text: l10n.statusBack,
        icon: Icons.wb_sunny_rounded,
        ground: AppColors.leafSoft,
        mark: AppColors.leaf,
        opens: false,
      );
    }
    return null;
  }
}

class _HealthLine extends ConsumerWidget {
  const _HealthLine(this.line, {required this.top});

  final _LineLook? line;
  final double top;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final line = this.line;
    return AnimatedSize(
      duration: AppMotion.reduced(context) ? Duration.zero : AppMotion.quick,
      curve: AppMotion.easeOut,
      alignment: Alignment.bottomCenter,
      child: line == null
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Material(
                color: line.ground,
                child: InkWell(
                  onTap: line.opens
                      ? () => openStatus(ref.read(routerProvider))
                      : null,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      top,
                      AppSpacing.md,
                      0,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        spacing: AppSpacing.md,
                        children: [
                          Icon(line.icon, size: 24, color: line.mark),
                          Expanded(
                            child: Text(
                              line.text,
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                          ),
                          if (line.opens)
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textSecondary,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
