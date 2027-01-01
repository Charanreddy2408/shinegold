import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// The one main thing to do on a page, always within reach of a thumb.
///
/// Give it to `Scaffold.bottomNavigationBar`, so messages slide in above it and
/// never cover it.
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          // The page fades out behind the button instead of ending at a line.
          const Positioned(
            top: -AppSpacing.xxl,
            left: 0,
            right: 0,
            height: AppSpacing.xxl,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.canvasClear, AppColors.canvas],
                  ),
                ),
              ),
            ),
          ),
          ColoredBox(
            color: AppColors.canvas,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 728),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
}
