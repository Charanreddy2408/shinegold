import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/contact_launcher.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/quick_action.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/user_avatar.dart';

/// A person or place at Shine Gold, and the two ways to reach them.
class ContactCard extends StatelessWidget {
  const ContactCard({
    super.key,
    required this.name,
    this.role,
    required this.mobile,
  });

  final String name;
  final String? role;
  final String mobile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ShineCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            Row(
              spacing: AppSpacing.md,
              children: [
                UserAvatar(name: name),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: text.titleMedium),
                      Text(role ?? mobile, style: text.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: QuickAction(
                      icon: Icons.call_rounded,
                      label: l10n.call,
                      onTap: () => ContactLauncher.callOrSnack(context, mobile),
                    ),
                  ),
                  Expanded(
                    child: QuickAction(
                      icon: Icons.chat_rounded,
                      label: l10n.whatsapp,
                      onTap: () =>
                          ContactLauncher.whatsappOrSnack(context, mobile),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
