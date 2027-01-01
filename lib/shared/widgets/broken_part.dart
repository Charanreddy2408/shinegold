import 'package:flutter/material.dart';

import '../../core/l10n/app_text.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Stands where a part of a page broke, so the rest of it can still be used.
/// Leans on nothing around it, because that may be what broke.
class BrokenPart extends StatelessWidget {
  const BrokenPart({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: AppColors.warningSoft,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                AppText.now.partBroken,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Anek',
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
        ),
      );
}
