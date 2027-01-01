import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../account/log_out.dart';
import '../farmers/farmers_screen.dart';
import '../nearby/admin_nearby_farms_screen.dart';
import '../password_reset/admin_password_reset_screen.dart';
import '../profile/admin_profile_screen.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/stat_tile.dart';

/// The rest of the admin app. The sheet closes first and only then opens the
/// chosen page, so going back lands on the tab and not on the sheet.
Future<void> showAdminMoreSheet(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  void open(Widget page) =>
      unawaited(Navigator.of(context).push(adminPageRoute<void>(page)));

  final chosen = await showShineSheet<VoidCallback>(
    context: context,
    title: l10n.moreOptions,
    builder: (sheet) => Column(
      children: [
        for (final (icon, color, title, subtitle, action) in [
          (
            Icons.near_me_rounded,
            AppColors.chart3,
            l10n.nearbyFarms,
            l10n.nearbyFarmsWithinKm,
            () => open(const AdminNearbyFarmsScreen()),
          ),
          (
            Icons.agriculture_rounded,
            AppColors.chart4,
            l10n.farmers,
            l10n.farmersSubtitle,
            () => open(const FarmersScreen()),
          ),
          (
            Icons.storefront_rounded,
            AppColors.chart1,
            l10n.storeTitle,
            l10n.storeLine,
            () => unawaited(context.push(AppRoutes.store)),
          ),
          (
            Icons.local_shipping_rounded,
            AppColors.chart2,
            l10n.procurement,
            l10n.procurementLine,
            () => unawaited(context.push(AppRoutes.procurement)),
          ),
          (
            Icons.lock_reset_rounded,
            AppColors.chart5,
            l10n.passwordResets,
            l10n.passwordResetsSubtitle,
            () => open(const AdminPasswordResetScreen()),
          ),
          (
            Icons.person_rounded,
            AppColors.chart1,
            l10n.profile,
            l10n.profileSubtitle,
            () => open(const AdminProfileScreen()),
          ),
          (
            Icons.language_rounded,
            AppColors.chart6,
            l10n.changeLanguage,
            l10n.changeLanguageSubtitle,
            () => unawaited(showLanguagePicker(context)),
          ),
        ])
          _MoreTile(
            icon: icon,
            color: color,
            title: title,
            subtitle: subtitle,
            onTap: () => Navigator.pop(sheet, action),
          ),
        const Divider(),
        _MoreTile(
          icon: Icons.logout_rounded,
          title: l10n.logout,
          subtitle: l10n.logoutSubtitle,
          color: AppColors.error,
          danger: true,
          onTap: () => Navigator.pop(sheet, () => unawaited(logOut(context))),
        ),
      ],
    ),
  );
  if (context.mounted) chosen?.call();
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.color,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color color;
  final bool danger;

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: 64,
        contentPadding: EdgeInsets.zero,
        leading: TintIcon(icon: icon, color: color, size: 40),
        horizontalTitleGap: AppSpacing.md,
        title: Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: danger ? color : null),
        ),
        subtitle: Text(subtitle),
        onTap: onTap,
      );
}
