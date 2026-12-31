import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/enums.dart';
import '../providers/auth_provider.dart';
import '../utils/aadhar_format.dart';
import '../utils/l10n_ext.dart';

/// Aadhar number that stays masked until a super admin taps the eye icon.
/// Other roles only ever see the last 4 digits.
class AadharNumberText extends ConsumerStatefulWidget {
  const AadharNumberText({
    super.key,
    required this.number,
    this.style,
    this.labelBuilder,
  });

  final String number;
  final TextStyle? style;

  /// Wraps the number in a label, such as "Aadhar: …".
  final String Function(String number)? labelBuilder;

  @override
  ConsumerState<AadharNumberText> createState() => _AadharNumberTextState();
}

class _AadharNumberTextState extends ConsumerState<AadharNumberText> {
  bool _revealed = false;

  @override
  void didUpdateWidget(AadharNumberText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.number != widget.number) _revealed = false;
  }

  @override
  Widget build(BuildContext context) {
    final canReveal =
        ref.watch(currentUserProvider)?.role == UserRole.superAdmin;
    final revealed = canReveal && _revealed;
    final shown =
        revealed ? groupAadhar(widget.number) : maskAadhar(widget.number);

    return Row(
      children: [
        Flexible(
          child: Text(
            widget.labelBuilder?.call(shown) ?? shown,
            style: widget.style,
          ),
        ),
        if (canReveal)
          IconButton(
            tooltip:
                revealed ? context.l10n.hideAadhar : context.l10n.showAadhar,
            visualDensity: VisualDensity.compact,
            iconSize: 18,
            color: AppColors.textMuted,
            onPressed: () => setState(() => _revealed = !_revealed),
            icon: Icon(
              revealed
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
      ],
    );
  }
}
