import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/bottom_action.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../auth/entry_scene.dart';
import 'language_rows.dart';

/// First-run language screen, shown once after a sign-in until the user
/// confirms. Deliberate logout re-arms it; a cold start with a live session
/// does not.
class LanguageSelectionScreen extends ConsumerWidget {
  const LanguageSelectionScreen({super.key});

  Future<void> _continue(BuildContext context, WidgetRef ref) async {
    await LocaleNotifier.markLanguagePromptDone();
    if (!context.mounted) return;
    context.go(
      AppRoutes.homeFor(ref.read(userRoleProvider)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return PopScope(
      // Nothing to go back to: the choice has to be made to move on.
      canPop: false,
      child: EntryScene(
        title: l10n.chooseLanguage,
        bottom: BottomAction(
          child: ShinePrimaryButton(
            label: l10n.continueLabel,
            onPressed: () => _continue(context, ref),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.lg,
            children: [
              const LanguageRows(),
              Text(
                l10n.changeLanguageLaterHint,
                textAlign: TextAlign.center,
                style: text.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
