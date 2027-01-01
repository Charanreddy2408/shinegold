import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import 'app_background.dart';
import 'balanced_text.dart';

/// Your own page, the same for a farmer, an executive and an admin: the photo
/// in a gold ring on the sky, who you are under it, then the settings.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.name,
    required this.role,
    required this.photo,
    required this.onRefresh,
    this.leading,
    required this.children,
  });

  final String name;

  /// What you are here, such as "Field executive · EXEC001".
  final String role;
  final Widget photo;
  final Future<void> Function() onRefresh;
  final Widget? leading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppBackground.hero(
        header: PageHeader(title: context.l10n.profile, leading: leading),
        onRefresh: onRefresh,
        hero: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Column(
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.sunGradient,
                  boxShadow: AppColors.chosenShadow,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfaceCard,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: photo,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Builder(
                builder: (context) {
                  final text = Theme.of(context).textTheme;
                  return Column(
                    spacing: AppSpacing.sm,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: BalancedText(
                          name,
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          style: text.headlineMedium,
                        ),
                      ),
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          color: Colors.white.withValues(alpha: 0.8),
                          shape: const StadiumBorder(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            role,
                            textAlign: TextAlign.center,
                            style: text.labelLarge,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        sheet: children,
      );
}
