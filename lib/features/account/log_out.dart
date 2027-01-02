import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../data/models/enums.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/farm_data.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_sheet.dart';

/// Asks first, because this cannot be undone in the field: signing in again
/// needs signal, a password and an answer about the language.
Future<void> logOut(BuildContext context) => showShineSheetBody(
      context: context,
      builder: (_) => const _LogOutSheet(),
    );

class _LogOutSheet extends ConsumerStatefulWidget {
  const _LogOutSheet();

  @override
  ConsumerState<_LogOutSheet> createState() => _LogOutSheetState();
}

class _LogOutSheetState extends ConsumerState<_LogOutSheet> {
  bool _busy = false;

  Future<void> _leave() async {
    setState(() => _busy = true);
    final router = GoRouter.of(context);
    // The opening again, and then the sign-in page. This sheet goes with the
    // page under it. Closing it here as well would close the new page, and
    // leave nothing but black.
    await ref
        .read(authProvider.notifier)
        .logout(leave: () => router.go(AppRoutes.welcome));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final waiting = ref.watch(queuedVisitsProvider).length;
    return ShineSheetBody(
      title: l10n.logoutQuestion,
      footer: ShinePrimaryButton(
        label: l10n.logout,
        isLoading: _busy,
        onPressed: _leave,
      ),
      child: Text(
        waiting > 0
            ? l10n.visitsOnlyOnPhone(waiting)
            : ref.watch(userRoleProvider) == UserRole.farmer
                ? l10n.logoutNeedsPassword
                : l10n.logoutNeedsSignal,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}
