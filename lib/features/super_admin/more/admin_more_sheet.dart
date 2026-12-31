import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../farmers/farmers_screen.dart';
import '../nearby/admin_nearby_farms_section.dart';
import '../password_reset/admin_password_reset_screen.dart';
import '../profile/admin_profile_screen.dart';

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
        for (final (icon, title, subtitle, action) in [
          (
            Icons.near_me_rounded,
            l10n.nearbyFarms,
            l10n.nearbyFarmsWithinKm,
            () => open(const AdminNearbyFarmsScreen()),
          ),
          (
            Icons.agriculture_rounded,
            l10n.farmers,
            l10n.farmersSubtitle,
            () => open(const FarmersScreen()),
          ),
          (
            Icons.lock_reset_rounded,
            l10n.passwordResets,
            l10n.passwordResetsSubtitle,
            () => open(const AdminPasswordResetScreen()),
          ),
          (
            Icons.person_rounded,
            l10n.profile,
            l10n.profileSubtitle,
            () => open(const AdminProfileScreen()),
          ),
          (
            Icons.language_rounded,
            l10n.changeLanguage,
            l10n.changeLanguageSubtitle,
            () => unawaited(showLanguagePicker(context)),
          ),
        ])
          _MoreTile(
            icon: icon,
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
          onTap: () => Navigator.pop(sheet, () async {
            await ref.read(authProvider.notifier).logout();
            if (context.mounted) context.go(AppRoutes.login);
          }),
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
    this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: 64,
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: color ?? AppColors.leaf),
        title: Text(title, style: TextStyle(color: color)),
        subtitle: Text(subtitle),
        onTap: onTap,
      );
}
