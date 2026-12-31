import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/harvest_reminder_provider.dart';
import '../../../shared/providers/locale_provider.dart';
import '../../../shared/services/notification_service.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/profile_photo_editor.dart';
import '../../../shared/widgets/setting_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../account/log_out.dart';
import '../../account/password_reset_steps.dart';
import 'home_location_sheet.dart';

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
      final count = await ref
          .read(harvestReminderSyncProvider)
          .sync(showTestNotification: true);
      if (count == 0) {
        await NotificationService.instance.showTestHarvestNotification();
      }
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
    return AppBackground(
      header: PageHeader(
        title: user.name,
        subtitle: '${l10n.fieldExecutive} · ${user.employeeId}',
      ),
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                0,
              ),
              child: Row(
                crossAxisAlignment: isCramped(context)
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                spacing: AppSpacing.xl,
                children: [
                  const ProfilePhotoEditor(),
                  Expanded(
                    child: Flex(
                      direction:
                          isCramped(context) ? Axis.vertical : Axis.horizontal,
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: isCramped(context) ? AppSpacing.sm : AppSpacing.lg,
                      children: [
                        _Count(user.farmsVisitedCount, l10n.farmsVisited),
                        _Count(user.onboardingCount, l10n.onboarded),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SectionHeader(title: l10n.contactDetails),
            RowGroup(
              indent: SettingRow.indent,
              children: [
                if (mobile.isNotEmpty)
                  SettingRow(
                    icon: Icons.phone_rounded,
                    title: l10n.mobile,
                    value: mobile,
                  ),
                SettingRow(
                  icon: Icons.home_rounded,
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
                  title: l10n.languageLabel,
                  value: LanguageList.nameOf(ref.watch(localeProvider)),
                  onTap: () => showLanguagePicker(context),
                ),
                // Reminders come from the phone; a browser has none.
                if (!kIsWeb)
                  SettingRow(
                    icon: Icons.notifications_rounded,
                    title: l10n.syncHarvestReminders,
                    value: l10n.testRemindersHelp,
                    busy: _checkingReminders,
                    onTap: _checkReminders,
                  ),
                SettingRow(
                  icon: Icons.lock_rounded,
                  title: l10n.password,
                  value: l10n.changePassword,
                  onTap: () => showPasswordResetSheet(context, user.employeeId),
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

class _Count extends StatelessWidget {
  const _Count(this.count, this.label);

  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final block = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$count', style: text.displaySmall),
          Text(label, style: text.bodyMedium),
        ],
      ),
    );
    return isCramped(context) ? block : Expanded(child: block);
  }
}
