import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';

/// Whether a real keyboard is in use.
///
/// Computers have one. A phone or tablet counts only after Ctrl or Cmd is
/// pressed, which no on-screen keyboard sends.
final ValueNotifier<bool> hasRealKeyboard = () {
  final notifier = ValueNotifier<bool>(
    switch (defaultTargetPlatform) {
      TargetPlatform.windows ||
      TargetPlatform.macOS ||
      TargetPlatform.linux =>
        true,
      _ => false,
    },
  );
  bool listen(KeyEvent event) {
    if (HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed) {
      notifier.value = true;
      HardwareKeyboard.instance.removeHandler(listen);
    }
    return false;
  }

  if (!notifier.value) HardwareKeyboard.instance.addHandler(listen);
  return notifier;
}();

bool get _isApple =>
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// The name of the main shortcut key on this computer.
String get commandKeyName => _isApple ? 'Cmd' : 'Ctrl';

/// True for Ctrl+[key], or Cmd+[key] on a Mac.
bool isCommand(KeyEvent event, LogicalKeyboardKey key) {
  final keyboard = HardwareKeyboard.instance;
  return event is KeyDownEvent &&
      event.logicalKey == key &&
      (_isApple ? keyboard.isMetaPressed : keyboard.isControlPressed) &&
      !keyboard.isAltPressed &&
      !keyboard.isShiftPressed;
}

/// Whether a key means a shortcut: nobody is typing and nothing is held down.
bool isPlainKey() {
  final keyboard = HardwareKeyboard.instance;
  return !keyboard.isAltPressed &&
      !keyboard.isMetaPressed &&
      !keyboard.isControlPressed &&
      FocusManager.instance.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<EditableText>() ==
          null;
}

/// Small keycaps beside an action. Takes no room without a real keyboard.
class KeyHint extends StatelessWidget {
  const KeyHint(this.keys, {super.key});

  final List<String> keys;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: hasRealKeyboard,
      builder: (context, show, _) => !show
          ? const SizedBox.shrink()
          : ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, key) in keys.indexed) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.xs),
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: AppColors.surfaceSunken,
                        shape: AppTheme.shape(
                          AppSpacing.radiusSm,
                          side: const BorderSide(color: AppColors.hairline),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                        child: Text(
                          key,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
