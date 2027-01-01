import 'dart:async';

import 'package:flutter/material.dart';

import '../../shared/widgets/corners.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/motion/morph_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/widgets/animated_loading.dart';
import '../../shared/widgets/icon_swap.dart';
import '../../shared/widgets/nudge.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/ux_components.dart';
import 'entry_scene.dart';

/// What the sign-in of a farmer and that of staff both have, in their own
/// words. Changing over, the one turns into the other.
class SameWords {
  final help = GlobalKey();
  final note = GlobalKey();
  final name = GlobalKey();
  final icon = GlobalKey();
}

/// The fields of a sign-in form on one card and the button right under them, no
/// higher than that. Whatever the language, the text size or the keyboard does,
/// the button stays in sight and only the fields scroll.
///
/// A mistake shakes the card, and above it opens why it was one. So does word of
/// a slow connection. The fields and the button never move.
class SignInBody extends StatelessWidget {
  const SignInBody({
    super.key,
    required this.same,
    required this.help,
    this.note,
    required this.fields,
    required this.mistakes,
    this.wrong = false,
    this.error,
    required this.busy,
    required this.onSignIn,
    required this.forgotLabel,
    required this.onForgot,
  });

  final SameWords same;
  final String help;

  /// More to know before typing, under [help].
  final Widget? note;
  final List<Widget> fields;

  /// How often something was wrong. One more shakes the card.
  final int mistakes;

  /// What was typed is wrong, not the signal or the server.
  final bool wrong;
  final String? error;
  final bool busy;
  final VoidCallback onSignIn;
  final String forgotLabel;
  final VoidCallback onForgot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final room = SheetRoom.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The fields say the same, so it gives its room to the field
                // outside, to what was wrong and to the keyboard.
                _Opens(
                  key: same.help,
                  open: error == null &&
                      room == SheetRoom.whole &&
                      MediaQuery.sizeOf(context).height >= 900,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: MorphText(help, style: text.bodyMedium),
                  ),
                ),
                _Opens(
                  key: same.note,
                  open: note != null,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: note,
                  ),
                ),
                _Why(error),
                _Opens(
                  child: SlowOperationNotice(
                    active: busy,
                    message: l10n.stillConnecting,
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  ),
                ),
                Nudge(
                  on: mistakes,
                  atOnce: false,
                  child: _FieldCard(wrong: wrong, fields: fields),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ShinePrimaryButton(
                label: l10n.signIn,
                busyLabel: l10n.signingIn,
                isLoading: busy,
                onPressed: onSignIn,
              ),
              _Opens(
                open: room != SheetRoom.short,
                // Out of reach for a moment, without blinking grey.
                child: IgnorePointer(
                  ignoring: busy,
                  child: TextButton(
                    onPressed: onForgot,
                    child: Text(forgotLabel, textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One white card on the glass for all the fields, with a line between them.
/// Its edge turns green while somebody types and red when it was wrong.
class _FieldCard extends StatefulWidget {
  const _FieldCard({required this.wrong, required this.fields});

  final bool wrong;
  final List<Widget> fields;

  @override
  State<_FieldCard> createState() => _FieldCardState();
}

class _FieldCardState extends State<_FieldCard> {
  static const _border = 1.5;

  bool _typing = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wrong = widget.wrong;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (typing) => setState(() => _typing = typing),
      child: AnimatedContainer(
        duration: AppMotion.shake,
        curve: Curves.easeOut,
        decoration: ShapeDecoration(
          color: AppColors.surfaceCard,
          shape: AppTheme.shape(
            AppSpacing.radiusLg,
            side: BorderSide(
              width: _border,
              color: wrong
                  ? AppColors.error
                  : _typing
                      ? AppColors.leaf
                      : AppColors.fieldOnGlass,
            ),
          ),
          shadows: AppColors.cardShadow,
        ),
        child: Theme(
          data: theme.copyWith(
            inputDecorationTheme: theme.inputDecorationTheme.copyWith(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              contentPadding: const EdgeInsets.fromLTRB(
                // In line with the words in the field.
                FieldIcon.width + 4,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              // The same for the larger digits of a farmer, so nothing moves
              // when changing over.
              prefixIconConstraints: const BoxConstraints(minHeight: 64),
              suffixIconColor: AppColors.textSecondary,
              prefixIconColor: WidgetStateColor.resolveWith(
                (states) => wrong || states.contains(WidgetState.error)
                    ? AppColors.error
                    : AppColors.leaf,
              ),
            ),
          ),
          child: Corners(
            outer: AppSpacing.radiusLg,
            // This border takes up room.
            gap: AppSpacing.lg + _border,
            child: Material(
              type: MaterialType.transparency,
              // A field that says what is missing is higher.
              child: _Opens(
                child: Column(
                  children: [
                    for (final (i, field) in widget.fields.indexed) ...[
                      if (i > 0) const Divider(indent: FieldIcon.width),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        child: field,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What is missing in a field of the card, with air between it and the line or
/// the edge under it.
Widget missingInField(BuildContext context, String message) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        message,
        style: Theme.of(context).inputDecorationTheme.errorStyle,
      ),
    );

/// What belongs in a field, in front of it. It takes the colour of the field.
class FieldIcon extends StatelessWidget {
  const FieldIcon(this.icon, {super.key});

  final IconData icon;

  /// With the air on both sides.
  static const double width = 72;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? AppColors.leaf;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: AnimatedContainer(
          duration: AppMotion.quick,
          width: 40,
          height: 40,
          decoration: ShapeDecoration(
            color: color == AppColors.error
                ? AppColors.errorSoft
                : AppColors.leafSoft,
            shape: AppTheme.shape(Corners.of(context, 12)),
          ),
          child: IconSwap.icon(icon, size: 24, color: color),
        ),
      ),
    );
  }
}

/// Something that comes and goes, or changes its height, without a jump. It
/// stays alive while it is away.
class _Opens extends StatelessWidget {
  const _Opens({super.key, this.open = true, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final time = open ? AppMotion.sheet : AppMotion.exit;
    return AnimatedSize(
      duration: AppMotion.reduced(context) ? Duration.zero : time,
      curve: AppMotion.easeOut,
      alignment: Alignment.topCenter,
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: open ? 1 : 0,
        child: ExcludeFocus(
          excluding: !open,
          child: AnimatedOpacity(
            opacity: open ? 1 : 0,
            duration: time,
            curve: AppMotion.easeOut,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Why it did not work. It comes up from behind the fields and lifts what is
/// above them, so what has to be typed again stays under the finger.
class _Why extends StatefulWidget {
  const _Why(this.error);

  final String? error;

  @override
  State<_Why> createState() => _WhyState();
}

class _WhyState extends State<_Why> {
  /// Still there to be read while it goes.
  late String? _said = widget.error;

  @override
  void didUpdateWidget(_Why old) {
    super.didUpdateWidget(old);
    final error = widget.error;
    if (error == null || error == old.error) return;
    _said = error;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          context,
          duration:
              AppMotion.reduced(context) ? Duration.zero : AppMotion.sheet,
          curve: AppMotion.easeOut,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => _Opens(
        open: widget.error != null,
        child: _said == null
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: FriendlyErrorBanner(
                  message: _said!,
                  icon: Icons.error_outline_rounded,
                ),
              ),
      );
}
