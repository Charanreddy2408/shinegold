import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/user_avatar.dart';
import 'admin_profile_screen.dart';

/// The admin's own photo in the corner of the dashboard. It opens their
/// profile, and the photo grows into the large one there.
class AccountButton extends ConsumerWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return IconButton(
      tooltip: context.l10n.profile,
      padding: const EdgeInsets.all(AppSpacing.xs),
      onPressed: () => unawaited(
        Navigator.of(context)
            .push(adminPageRoute<void>(const AdminProfileScreen())),
      ),
      icon: DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceCard,
          boxShadow: AppColors.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: OwnPhoto(
            child: UserAvatar(
              name: user?.name ?? '',
              photoUrl: user?.profilePhotoUrl,
              radius: 20,
            ),
          ),
        ),
      ),
    );
  }
}

/// The admin's photo, the same one on the dashboard and on the profile: it
/// flies from the one to the other.
class OwnPhoto extends ConsumerWidget {
  const OwnPhoto({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => HeroMode(
        enabled: !AppMotion.reduced(context),
        child: Hero(
          tag: OwnPhoto,
          transitionOnUserGestures: true,
          // Drawn large and made smaller, so it is sharp all the way. The
          // camera on the large one waits until it has landed.
          flightShuttleBuilder: (_, __, ___, ____, _____) {
            final user = ref.read(currentUserProvider);
            return FittedBox(
              child: UserAvatar(
                name: user?.name ?? '',
                photoUrl: user?.profilePhotoUrl,
                radius: 48,
              ),
            );
          },
          child: child,
        ),
      );
}
