import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/farmer_login.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/profile_page.dart';
import '../../../shared/widgets/setting_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../account/log_out.dart';
import '../../status/status_row.dart';
import 'change_farmer_password.dart';

/// Who is signed in, the language, the password, and the office number.
class FarmerProfileScreen extends ConsumerWidget {
  const FarmerProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    // Only for the moment between logging out and the login screen.
    if (user == null) return const Scaffold();
    final l10n = context.l10n;
    final office = ref
        .watch<FarmerAccount?>(farmerAccountProvider.select((a) => a.data))
        ?.officeMobile;
    return Scaffold(
      body: ProfilePage(
        name: user.name,
        role: l10n.farmer,
        photo: UserAvatar(
          name: user.name,
          photoUrl: user.profilePhotoUrl,
          radius: 48,
        ),
        onRefresh: ref.read(farmerAccountProvider.notifier).refresh,
        children: [
          RowGroup(
            indent: SettingRow.indent,
            children: [
              SettingRow(
                icon: Icons.phone_rounded,
                color: AppColors.chart1,
                title: l10n.mobileNumber,
                value: user.mobile,
              ),
              if (user.employeeId.isNotEmpty)
                SettingRow(
                  icon: Icons.badge_rounded,
                  color: AppColors.chart4,
                  title: l10n.farmerId,
                  value: showFarmerId(user.employeeId),
                ),
              SettingRow(
                icon: Icons.translate_rounded,
                color: AppColors.chart3,
                title: l10n.languageLabel,
                value: LanguageList.nameOf(ref.watch(localeProvider)),
                onTap: () => showLanguagePicker(context),
              ),
              SettingRow(
                icon: Icons.lock_rounded,
                color: AppColors.chart5,
                title: l10n.password,
                value: l10n.changePassword,
                onTap: () => showChangeFarmerPassword(context),
              ),
              const StatusRow(),
            ],
          ),
          if (office != null) ...[
            SectionHeader(title: l10n.shineGoldOffice),
            RowGroup(
              indent: SettingRow.indent,
              children: [
                SettingRow(
                  icon: Icons.call_rounded,
                  color: AppColors.chart1,
                  title: l10n.call,
                  value: office,
                  onTap: () => ContactLauncher.callOrSnack(context, office),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          RowGroup(
            children: [
              SettingRow(
                icon: Icons.logout_rounded,
                title: l10n.logout,
                danger: true,
                onTap: () => logOut(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
