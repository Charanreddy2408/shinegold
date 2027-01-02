import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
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
        hero: PersonHead(name: name, role: role, photo: photo),
        sheet: children,
      );
}

/// A person on the sky: the photo in a gold ring, the name under it, and what
/// they are.
class PersonHead extends StatelessWidget {
  const PersonHead({
    super.key,
    required this.name,
    required this.role,
    required this.photo,
    this.nameKey,
    this.mark,
    this.line,
  });

  final String name;

  /// What they are here, such as "Field executive · EXEC001".
  final String role;
  final Widget photo;

  /// To know when the name has scrolled away.
  final Key? nameKey;

  /// Something about them that must not be missed, such as "Blocked".
  final Widget? mark;

  /// A last line, such as the mobile number.
  final String? line;

  @override
  Widget build(BuildContext context) => Padding(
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
                      key: nameKey,
                      width: double.infinity,
                      child: BalancedText(
                        name,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        style: text.headlineMedium,
                      ),
                    ),
                    if (mark != null) mark!,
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
                    if (line != null)
                      Text(
                        line!,
                        textAlign: TextAlign.center,
                        style: text.titleMedium,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      );
}

/// The name of a page's person, small in the bar once the large one is gone.
class NameInBar extends StatelessWidget {
  const NameInBar({
    super.key,
    required this.name,
    required this.large,
    required this.scroll,
  });

  final String name;

  /// On the large name.
  final GlobalKey large;
  final ScrollController scroll;

  /// Whether the large name is above the top of the page.
  bool _gone() {
    final name = large.currentContext?.findRenderObject();
    if (!scroll.hasClients || name is! RenderBox || !name.hasSize) return false;
    final top = RenderAbstractViewport.maybeOf(name)
        ?.getOffsetToReveal(name, 0)
        .offset;
    return top != null && scroll.offset >= top + name.size.height;
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: ListenableBuilder(
          listenable: scroll,
          builder: (context, child) {
            final gone = _gone();
            final still = AppMotion.reduced(context);
            return AnimatedSlide(
              offset: gone || still ? Offset.zero : const Offset(0, 0.4),
              duration: gone ? AppMotion.quick : AppMotion.exit,
              curve: AppMotion.easeOut,
              child: AnimatedOpacity(
                opacity: gone ? 1 : 0,
                duration: gone ? AppMotion.quick : AppMotion.exit,
                curve: AppMotion.easeOut,
                child: child,
              ),
            );
          },
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      );
}
