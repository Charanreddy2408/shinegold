import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/profile_photo_editor.dart';
import '../../../shared/widgets/setting_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../account/log_out.dart';
import '../../account/new_password_fields.dart';

class AdminProfileScreen extends ConsumerWidget {
  const AdminProfileScreen({super.key});

  /// One value in a sheet, saved to the person's own account.
  Future<void> _edit(
    BuildContext context, {
    required String title,
    required String label,
    required IconData icon,
    required String value,
    required String save,
    required String saved,
    required FormFieldValidator<String> validator,
    required Future<void> Function(String text) onSave,
    TextInputType? keyboard,
  }) async {
    final text = TextEditingController(text: value);
    final done = await showAdminFormSheet(
      context: context,
      title: title,
      subtitle: null,
      submitLabel: save,
      fields: [
        AdminFormField(
          controller: text,
          label: label,
          icon: icon,
          keyboardType: keyboard,
          textInputAction: TextInputAction.done,
          validator: validator,
        ),
      ],
      onSubmit: () => onSave(text.text.trim()),
    );
    disposeSheetControllers([text]);
    if (done == true && context.mounted) showShineToast(context, saved);
  }

  Future<void> _changePassword(BuildContext context, WidgetRef ref) async {
    final password = TextEditingController();
    final again = TextEditingController();
    final done = await showAdminFormSheet(
      context: context,
      title: context.l10n.changePassword,
      subtitle: null,
      submitLabel: context.l10n.updatePassword,
      fields: [NewPasswordFields(password: password, again: again)],
      onSubmit: () async {
        await ref.read(authProvider.notifier).changeAdminPassword(
              newPassword: password.text,
              confirmPassword: again.text,
            );
        TextInput.finishAutofillContext();
      },
    );
    disposeSheetControllers([password, again]);
    if (done == true && context.mounted) {
      showShineToast(context, context.l10n.passwordUpdated);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    // Only for the moment between logging out and the login screen.
    if (user == null) return const Scaffold();

    final l10n = context.l10n;
    final auth = ref.read(authProvider.notifier);
    final mobile = user.mobile?.trim() ?? '';
    final address = user.address?.trim() ?? '';
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: AppBackground(
        header: PageHeader(
          title: user.name,
          subtitle: l10n.superAdminId(user.employeeId),
          leading: const BackButton(),
        ),
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                0,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ProfilePhotoEditor(),
              ),
            ),
            SectionHeader(title: l10n.contactDetails),
            RowGroup(
              indent: SettingRow.indent,
              children: [
                SettingRow(
                  icon: Icons.phone_rounded,
                  title: l10n.mobileNumber,
                  value: mobile.isEmpty ? l10n.enterMobileNumber : mobile,
                  onTap: () => _edit(
                    context,
                    title: l10n.mobileNumber,
                    label: l10n.mobileNumber,
                    icon: Icons.phone_rounded,
                    value: mobile,
                    keyboard: TextInputType.phone,
                    save: l10n.saveMobileNumber,
                    saved: l10n.mobileNumberUpdated,
                    validator: (text) =>
                        (text ?? '').replaceAll(RegExp(r'\D'), '').length < 10
                            ? l10n.enterValidMobile
                            : null,
                    onSave: (text) => auth.updateProfile(mobileNumber: text),
                  ),
                ),
                SettingRow(
                  icon: Icons.location_on_rounded,
                  title: l10n.officeAddress,
                  value: address.isEmpty ? l10n.enterYourAddress : address,
                  onTap: () => _edit(
                    context,
                    title: l10n.officeAddress,
                    label: l10n.officeAddress,
                    icon: Icons.location_on_rounded,
                    value: address,
                    save: l10n.saveAddress,
                    saved: l10n.officeAddressUpdated,
                    validator: (text) => (text ?? '').trim().isEmpty
                        ? l10n.enterYourAddress
                        : null,
                    onSave: (text) => auth.updateProfile(address: text),
                  ),
                ),
              ],
            ),
            SectionHeader(title: l10n.appSettings),
            RowGroup(
              indent: SettingRow.indent,
              children: [
                SettingRow(
                  icon: Icons.translate_rounded,
                  title: l10n.languageLabel,
                  value: LanguageList.nameOf(ref.watch(localeProvider)),
                  onTap: () => showLanguagePicker(context),
                ),
                SettingRow(
                  icon: Icons.lock_rounded,
                  title: l10n.password,
                  value: l10n.changePassword,
                  onTap: () => _changePassword(context, ref),
                ),
              ],
            ),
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
