import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'shine_image.dart';

/// Displays a user's profile photo, or their initials (WhatsApp-style) when
/// no photo is available.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 24,
    this.backgroundColor,
    this.textStyle,
  });

  final String name;
  final String? photoUrl;
  final double radius;
  final Color? backgroundColor;
  final TextStyle? textStyle;

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }

  bool get _hasPhoto => photoUrl != null && photoUrl!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final letters = CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? AppColors.identity(name),
      child: Text(
        initials(name),
        textScaler: TextScaler.noScaling,
        style: textStyle ??
            Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white,
                  fontSize: radius * 0.75,
                ),
      ),
    );
    if (!_hasPhoto) return ExcludeSemantics(child: letters);
    final size = radius * 2;
    // The initials stay until the photo is there, and if it never comes.
    return ExcludeSemantics(
      child: ShineImage(
        url: photoUrl!,
        width: size,
        height: size,
        radius: radius,
        placeholder: letters,
      ),
    );
  }
}
