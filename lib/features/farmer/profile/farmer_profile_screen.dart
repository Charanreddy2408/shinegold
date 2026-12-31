import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/setting_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../account/log_out.dart';
import 'change_pin_sheet.dart';

/// Who is signed in, the language, the PIN, and the office number.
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
      body: AppBackground(
        header: PageHeader(
          titleWidget: Row(
            spacing: AppSpacing.md,
            children: [
              UserAvatar(
                name: user.name,
                photoUrl: user.profilePhotoUrl,
                radius: 28,
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    user.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              ),
            ],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          children: [
            const SizedBox(height: AppSpacing.sm),
            RowGroup(
              indent: SettingRow.indent,
              children: [
                SettingRow(
                  icon: Icons.phone_rounded,
                  title: l10n.mobileNumber,
                  value: user.mobile,
                ),
                SettingRow(
                  icon: Icons.translate_rounded,
                  title: l10n.languageLabel,
                  value: LanguageList.nameOf(ref.watch(localeProvider)),
                  onTap: () => showLanguagePicker(context),
                ),
                SettingRow(
                  icon: Icons.lock_rounded,
                  title: l10n.pinLabel,
                  value: l10n.changePin,
                  onTap: () => showChangePinSheet(context),
                ),
              ],
            ),
            if (office != null) ...[
              SectionHeader(title: l10n.shineGoldOffice),
              RowGroup(
                indent: SettingRow.indent,
                children: [
                  SettingRow(
                    icon: Icons.call_rounded,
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
      ),
    );
  }
}
