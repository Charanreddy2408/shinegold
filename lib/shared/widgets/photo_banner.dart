import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import 'balanced_text.dart';
import 'shine_card.dart';

/// The app's own photos. Where they come from: assets/photos/README.md.
enum ShinePhoto {
  sowing(Alignment(-0.15, 0.1)),
  harvest(Alignment(0.3, 0.2)),
  seedling(Alignment(0.1, 0));

  const ShinePhoto(this.focus);

  /// What stays in sight when the picture is cut.
  final Alignment focus;

  /// One picture for one thing, the same every time it is shown.
  static ShinePhoto of(String key) =>
      values[key.codeUnits.fold(7, (n, unit) => (n * 31 + unit) & 0xFFFFFF) %
          values.length];

  Widget get picture => Image.asset(
        'assets/photos/$name.webp',
        fit: BoxFit.cover,
        alignment: focus,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) =>
            const ColoredBox(color: AppColors.leafSoft),
      );
}

/// A real photo across the page with a few words on its calm side. The words
/// are dark on light mist, so they read in the sun as well.
class PhotoBanner extends StatelessWidget {
  const PhotoBanner({
    super.key,
    required this.photo,
    required this.title,
    this.line,
    this.onTap,
    this.wordsAtEnd = false,
  });

  final ShinePhoto photo;
  final String title;
  final String? line;
  final VoidCallback? onTap;

  /// For a photo whose subject stands at the start.
  final bool wordsAtEnd;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final from = wordsAtEnd
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart;
    final to = wordsAtEnd
        ? AlignmentDirectional.centerStart
        : AlignmentDirectional.centerEnd;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: ShineCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: ClipPath(
          clipper: ShapeBorderClipper(
            shape: AppTheme.shape(AppSpacing.radiusLg),
          ),
          child: Stack(
            children: [
              // The photo keeps to its own side, so nobody in it stands
              // behind the words.
              Positioned.fill(
                child: Align(
                  alignment: to,
                  child: FractionallySizedBox(
                    widthFactor: 0.68,
                    heightFactor: 1,
                    child: photo.picture,
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: from,
                      end: to,
                      colors: const [
                        Color(0xFFFDFDF3),
                        Color(0xFFFDFDF3),
                        Color(0x00FDFDF3),
                      ],
                      stops: const [0, 0.33, 0.66],
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 112),
                child: Align(
                  alignment: from,
                  heightFactor: 1,
                  child: FractionallySizedBox(
                    widthFactor: 0.54,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BalancedText(title, style: text.titleMedium),
                          if (line != null) Text(line!, style: text.bodyMedium),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
