import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/harvest_reminder_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/services/notification_service.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/profile_page.dart';
import '../../../shared/widgets/profile_photo_editor.dart';
import '../../../shared/widgets/setting_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/stat_tile.dart';
import '../../account/log_out.dart';
import '../../account/password_reset_steps.dart';
import 'home_location_sheet.dart';
import '../../status/status_row.dart';

class ExecutiveProfileScreen extends ConsumerStatefulWidget {
  const ExecutiveProfileScreen({super.key});

  @override
  ConsumerState<ExecutiveProfileScreen> createState() =>
      _ExecutiveProfileScreenState();
}

class _ExecutiveProfileScreenState
    extends ConsumerState<ExecutiveProfileScreen> {
  bool _checkingReminders = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    try {
      await ref.read(authProvider.notifier).refreshUser();
    } catch (_) {
      // What the phone already knows stays on screen.
    }
  }

  Future<void> _changeHome() async {
    if (await showHomeLocationSheet(context) != true || !mounted) return;
    bumpAppRefresh(ref);
    showShineToast(context, context.l10n.homeLocationUpdated);
  }

  /// Fetches the coming harvests again and sends one message to this phone, so
  /// the person sees for themselves that reminders arrive.
  Future<void> _checkReminders() async {
    setState(() => _checkingReminders = true);
    try {
      final count = await ref.read(harvestReminderSyncProvider).sync();
      if (count >= 0) await NotificationService.instance.showTest();
      if (!mounted) return;
      final l10n = context.l10n;
      showShineToast(
        context,
        count < 0
            ? l10n.couldNotSyncReminders
            : l10n.harvestRemindersScheduledTest(count),
        isError: count < 0,
      );
    } finally {
      if (mounted) setState(() => _checkingReminders = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(appRefreshProvider, (_, __) => _refresh());
    final user = ref.watch(currentUserProvider);
    // Only for the moment between logging out and the login screen.
    if (user == null) return const SizedBox.shrink();

    final l10n = context.l10n;
    final address = user.address?.trim() ?? '';
    final mobile = user.mobile?.trim() ?? '';
    final hasHome = user.homeLat != null && user.homeLng != null;
    return ProfilePage(
      name: user.name,
      role: '${l10n.fieldExecutive} · ${user.employeeId}',
      photo: const ProfilePhotoEditor(radius: 48),
      onRefresh: _refresh,
      children: [
        StatGrid(
          children: [
            StatTile(
              icon: Icons.directions_walk_rounded,
              label: l10n.farmsVisited,
              value: user.farmsVisitedCount.toDouble(),
              color: AppColors.chart1,
            ),
            StatTile(
              icon: Icons.add_location_alt_rounded,
              label: l10n.onboarded,
              value: user.onboardingCount.toDouble(),
              color: AppColors.chart3,
            ),
          ],
        ),
        SectionHeader(title: l10n.contactDetails),
        RowGroup(
          indent: SettingRow.indent,
          children: [
            if (mobile.isNotEmpty)
              SettingRow(
                icon: Icons.phone_rounded,
                color: AppColors.chart1,
                title: l10n.mobile,
                value: mobile,
              ),
            SettingRow(
              icon: Icons.home_rounded,
              color: AppColors.chart2,
              title: l10n.homeLocation,
              value: !hasHome
                  ? l10n.notSetNearbyFarms
                  : address.isEmpty
                      ? l10n.usedForNearbyFarms
                      : address,
              onTap: _changeHome,
            ),
          ],
        ),
        SectionHeader(title: l10n.appSettings),
        RowGroup(
          indent: SettingRow.indent,
          children: [
            SettingRow(
              icon: Icons.translate_rounded,
              color: AppColors.chart3,
              title: l10n.languageLabel,
              value: LanguageList.nameOf(ref.watch(localeProvider)),
              onTap: () => showLanguagePicker(context),
            ),
            // Reminders come from the phone; a browser has none.
            if (!kIsWeb)
              SettingRow(
                icon: Icons.notifications_rounded,
                color: AppColors.chart4,
                title: l10n.syncHarvestReminders,
                value: l10n.testRemindersHelp,
                busy: _checkingReminders,
                onTap: _checkReminders,
              ),
            SettingRow(
              icon: Icons.lock_rounded,
              color: AppColors.chart5,
              title: l10n.password,
              value: l10n.changePassword,
              onTap: () => showPasswordResetSheet(context, user.employeeId),
            ),
            const StatusRow(),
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
    );
  }
}
