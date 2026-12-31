import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/locale_provider.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/bottom_action.dart';
import '../../shared/widgets/language_picker.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_logo.dart';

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
      child: Scaffold(
        body: AppBackground(
          maxWidth: 440,
          header: PageHeader(
            titleWidget: Row(
              spacing: AppSpacing.md,
              children: [
                const ShineLogo(size: 64),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Builder(
                      builder: (context) => BalancedText(
                        l10n.chooseLanguage,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                Text(l10n.changeLanguageLaterHint, style: text.bodyLarge),
                const LanguageList(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: BottomAction(
          child: ShinePrimaryButton(
            label: l10n.continueLabel,
            onPressed: () => _continue(context, ref),
          ),
        ),
      ),
    );
  }
}
