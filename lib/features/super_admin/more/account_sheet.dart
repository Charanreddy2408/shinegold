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
import '../../../shared/widgets/user_avatar.dart';
import '../../account/log_out.dart';
import '../farmers/farmers_screen.dart';
import '../nearby/admin_nearby_farms_screen.dart';
import '../password_reset/admin_password_reset_screen.dart';
import '../profile/admin_profile_screen.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/stat_tile.dart';
import '../../../shared/widgets/status_chip.dart';

/// The admin's own photo in the corner of the dashboard. It opens the account
/// and the rest of the app.
class AccountButton extends ConsumerWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return IconButton(
      tooltip: context.l10n.yourAccount,
      padding: const EdgeInsets.all(AppSpacing.xs),
      onPressed: () => unawaited(showAccountSheet(context, ref)),
      icon: DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceCard,
          boxShadow: AppColors.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: UserAvatar(
            name: user?.name ?? '',
            photoUrl: user?.profilePhotoUrl,
            radius: 20,
          ),
        ),
      ),
    );
  }
}

/// Who is signed in, and the rest of the admin app. The sheet closes first and
/// only then opens the chosen page, so going back lands on the tab and not on
/// the sheet.
Future<void> showAccountSheet(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  final user = ref.read(currentUserProvider);
  void open(Widget page) =>
      unawaited(Navigator.of(context).push(adminPageRoute<void>(page)));

  final chosen = await showShineSheetBody<VoidCallback>(
    context: context,
    builder: (sheet) => ShineSheetBody(
      leading: user == null
          ? null
          : UserAvatar(
              name: user.name,
              photoUrl: user.profilePhotoUrl,
              radius: 28,
            ),
      title: user?.name ?? l10n.moreOptions,
      subtitle: user == null ? null : l10n.superAdminId(user.employeeId),
      child: Column(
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
              Icons.forum_rounded,
              l10n.interactions,
              l10n.leadsOfTeamLine,
              () => unawaited(context.push(AppRoutes.interactions)),
            ),
            (
              Icons.storefront_rounded,
              l10n.storeTitle,
              l10n.storeLine,
              () => unawaited(context.push(AppRoutes.store)),
            ),
            (
              Icons.local_shipping_rounded,
              l10n.procurement,
              l10n.procurementLine,
              () => unawaited(context.push(AppRoutes.procurement)),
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
            danger: true,
            onTap: () => Navigator.pop(sheet, () => unawaited(logOut(context))),
          ),
        ],
      ),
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
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => ListTile(
        minTileHeight: 64,
        contentPadding: EdgeInsets.zero,
        leading: TintIcon(
          icon: icon,
          tone: danger ? ShineTone.problem : ShineTone.done,
        ),
        horizontalTitleGap: AppSpacing.lg,
        title: Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: danger ? AppColors.error : null),
        ),
        subtitle: Text(subtitle),
        onTap: onTap,
      );
}
