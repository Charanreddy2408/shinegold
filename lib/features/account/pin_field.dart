import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/utils/l10n_ext.dart';

/// How many numbers a farmer's PIN has.
const int pinLength = 6;

/// 111111, 123456 and 654321: the first ones anybody would try.
bool isEasyPin(String pin) {
  final steps = {
    for (var i = 1; i < pin.length; i++)
      pin.codeUnitAt(i) - pin.codeUnitAt(i - 1),
  };
  return steps.length == 1 && steps.first.abs() <= 1;
}

/// A PIN in six boxes, typed on the number pad. It is one text field, so paste
/// and the phone's own password filling work as anywhere else.
class PinField extends StatefulWidget {
  const PinField({
    super.key,
    required this.controller,
    required this.label,
    this.focusNode,
    this.hint = AutofillHints.password,
    this.hidden = true,
    this.validator,
    this.onChanged,
    this.onComplete,
  });

  final TextEditingController controller;
  final String label;
  final FocusNode? focusNode;

  /// One of [AutofillHints].
  final String hint;

  /// Whether it starts as dots. A new PIN is better seen than typed twice.
  final bool hidden;

  /// Checked after the length.
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;

  /// The last number was typed.
  final VoidCallback? onComplete;

  @override
  State<PinField> createState() => _PinFieldState();
}

class _PinFieldState extends State<PinField> {
  late bool _hidden = widget.hidden;
  FocusNode? _own;

  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return FormField<String>(
      validator: (_) => widget.controller.text.length != pinLength
          ? l10n.enterWholePin
          : widget.validator?.call(widget.controller.text),
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Text(widget.label, style: text.titleSmall),
                ),
              ),
              IconButton(
                alignment: AlignmentDirectional.centerEnd,
                padding: EdgeInsets.zero,
                tooltip: _hidden ? l10n.showPin : l10n.hidePin,
                icon: Icon(
                  _hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
            ],
          ),
          Stack(
            children: [
              ExcludeSemantics(
                child: ListenableBuilder(
                  listenable: Listenable.merge([widget.controller, _focus]),
                  builder: (context, _) => Row(
                    spacing: AppSpacing.sm,
                    children: [
                      for (var i = 0; i < pinLength; i++)
                        Expanded(child: _box(i, field.hasError)),
                    ],
                  ),
                ),
              ),
              // The real field lies over the boxes and draws nothing itself.
              Positioned.fill(
                child: Semantics(
                  label: widget.label,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    // Keeps screen readers and keyboards from repeating it.
                    obscureText: _hidden,
                    showCursor: false,
                    autocorrect: false,
                    enableSuggestions: false,
                    enableIMEPersonalizedLearning: false,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autofillHints: [widget.hint],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(pinLength),
                    ],
                    style: const TextStyle(color: Colors.transparent),
                    decoration: const InputDecoration(
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    onChanged: (pin) {
                      if (field.hasError) field.reset();
                      widget.onChanged?.call(pin);
                      if (pin.length == pinLength) widget.onComplete?.call();
                    },
                  ),
                ),
              ),
            ],
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  field.errorText!,
                  style: text.bodySmall?.copyWith(color: AppColors.error),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _box(int i, bool wrong) {
    final pin = widget.controller.text;
    final here = _focus.hasFocus && i == pin.length.clamp(0, pinLength - 1);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: AppColors.surfaceCard,
        shape: AppTheme.shape(
          AppSpacing.radiusMd,
          side: BorderSide(
            color: wrong
                ? AppColors.error
                : here
                    ? AppColors.leaf
                    : AppColors.field,
            width: here ? 2 : 1,
          ),
        ),
      ),
      child: SizedBox(
        height: 60,
        child: Center(
          child: Text(
            i >= pin.length
                ? ''
                : _hidden
                    ? '•'
                    : pin[i],
            textScaler: TextScaler.noScaling,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
      ),
    );
  }
}
