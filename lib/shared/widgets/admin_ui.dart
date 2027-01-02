import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import 'icon_swap.dart';
import 'shine_buttons.dart';
import 'shine_sheet.dart';
import 'ux_components.dart';
import '../utils/l10n_ext.dart';

/// The one form sheet for admin tasks. Mistakes and server errors show inside
/// it, and it returns true once [onSubmit] has worked.
Future<bool?> showAdminFormSheet({
  required BuildContext context,
  required String title,
  required String? subtitle,
  required List<Widget> fields,
  required String submitLabel,
  required Future<void> Function() onSubmit,
}) =>
    showShineSheetBody<bool>(
      context: context,
      builder: (_) => _AdminFormSheet(
        title: title,
        subtitle: subtitle,
        fields: fields,
        submitLabel: submitLabel,
        onSubmit: onSubmit,
      ),
    );

/// Dispose text controllers after the bottom sheet has finished unmounting.
/// Calling [TextEditingController.dispose] immediately causes rebuild crashes
/// while the sheet / keyboard is still animating closed.
void disposeSheetControllers(Iterable<TextEditingController> controllers) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      for (final controller in controllers) {
        controller.dispose();
      }
    });
  });
}

class _AdminFormSheet extends StatefulWidget {
  const _AdminFormSheet({
    required this.title,
    required this.subtitle,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
  });

  final String title;
  final String? subtitle;
  final List<Widget> fields;
  final String submitLabel;
  final Future<void> Function() onSubmit;

  @override
  State<_AdminFormSheet> createState() => _AdminFormSheetState();
}

class _AdminFormSheetState extends State<_AdminFormSheet> {
  bool _submitting = false;
  String? _error;
  bool _attemptedSubmit = false;
  final _formKey = GlobalKey<FormState>();

  Future<void> _handleSubmit() async {
    if (_submitting) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _attemptedSubmit = true);

    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      setState(() => _error = context.l10n.pleaseFixHighlightedFields);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = formatApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: _attemptedSubmit
          ? AutovalidateMode.always
          : AutovalidateMode.onUserInteraction,
      child: ShineSheetBody(
        title: widget.title,
        subtitle: widget.subtitle,
        footer: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Beside the button, so it is seen without scrolling.
            if (_error != null) ...[
              FriendlyErrorBanner(
                message: _error!,
                icon: Icons.error_outline_rounded,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            ShinePrimaryButton(
              label: widget.submitLabel,
              isLoading: _submitting,
              onPressed: _submitting ? null : _handleSubmit,
            ),
          ],
        ),
        child: Column(
          children: [
            for (final field in widget.fields)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                child: field,
              ),
          ],
        ),
      ),
    );
  }
}

/// Polished admin form field with icon and filled style.
/// When [obscureText] is true, shows a visibility eye toggle.
class AdminFormField extends StatefulWidget {
  const AdminFormField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.hint,
    this.validator,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputAction? textInputAction;

  @override
  State<AdminFormField> createState() => _AdminFormFieldState();
}

class _AdminFormFieldState extends State<AdminFormField> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
  }

  @override
  void didUpdateWidget(covariant AdminFormField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.obscureText != widget.obscureText && widget.obscureText) {
      _obscured = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: widget.obscureText && _obscured,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        errorMaxLines: 3,
        prefixIcon: Icon(widget.icon),
        suffixIcon: widget.obscureText
            ? IconButton(
                tooltip: _obscured
                    ? context.l10n.showPassword
                    : context.l10n.hidePassword,
                icon: IconSwap.icon(
                  _obscured
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textMuted,
                ),
                onPressed: () => setState(() => _obscured = !_obscured),
              )
            : null,
      ),
    );
  }
}

PageRoute<T> adminPageRoute<T>(Widget page) =>
    MaterialPageRoute<T>(builder: (_) => page);
