import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import '../utils/number_input.dart';
import 'choice_grid.dart';
import 'shine_buttons.dart';
import 'shine_sheet.dart';
import 'shine_toast.dart';
import 'ux_components.dart';

/// A sheet that sends something. It closes with `true` when that worked, and
/// stays open with the reason when it did not.
class SendSheet extends StatefulWidget {
  const SendSheet({
    super.key,
    required this.title,
    this.help,
    required this.button,
    this.quiet = false,
    required this.problem,
    required this.send,
    this.child,
  });

  final String title;
  final String? help;
  final String button;

  /// For taking something back: not in gold.
  final bool quiet;

  /// What is still missing. Empty when the fields say it themselves, null when
  /// it may be sent.
  final String? Function() problem;
  final Future<void> Function() send;
  final Widget? child;

  @override
  State<SendSheet> createState() => SendSheetState();
}

class SendSheetState extends State<SendSheet> {
  bool _busy = false;
  String? _error;

  Future<void> submit() async {
    if (_busy) return;
    final problem = widget.problem();
    if (problem != null) return setState(() => _error = problem);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.send();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = formatApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return ShineSheetBody(
      title: widget.title,
      subtitle: widget.help,
      footer: widget.quiet
          ? ShineSecondaryButton(
              label: widget.button,
              isLoading: _busy,
              onPressed: submit,
            )
          : ShinePrimaryButton(
              label: widget.button,
              isLoading: _busy,
              onPressed: submit,
            ),
      child: IgnorePointer(
        ignoring: _busy,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            if (widget.child != null) widget.child!,
            if (error != null && error.isNotEmpty)
              FriendlyErrorBanner(
                message: error,
                icon: Icons.error_outline_rounded,
              ),
          ],
        ),
      ),
    );
  }
}

/// Opens [sheet], a widget that builds a [SendSheet], and says [done] when it
/// worked.
Future<bool> openSendSheet(
  BuildContext context,
  Widget sheet, {
  String? done,
}) async {
  final worked = await showShineSheetBody<bool>(
    context: context,
    builder: (_) => sheet,
  );
  if (worked == true && done != null && context.mounted) {
    showShineToast(context, done);
  }
  return worked == true;
}

/// "This cannot be taken back" with one button.
Future<bool> showSureSheet(
  BuildContext context, {
  required String title,
  required String help,
  required Future<void> Function() send,
  String? done,
}) =>
    openSendSheet(
      context,
      SendSheet(
        title: title,
        help: help,
        button: title,
        quiet: true,
        problem: () => null,
        send: send,
      ),
      done: done,
    );

/// One field and one button.
class AskSheet extends ConsumerStatefulWidget {
  const AskSheet({
    super.key,
    required this.title,
    this.help,
    required this.label,
    this.start = '',
    this.letters,
    String? button,
    required this.check,
    required this.send,
  }) : button = button ?? title;

  final String title;
  final String? help;
  final String label;
  final String start;

  /// Only these can be typed, on the number pad. Words when left out.
  final TextInputFormatter? letters;
  final String button;
  final String? Function(String text) check;
  final Future<void> Function(WidgetRef ref, String text) send;

  @override
  ConsumerState<AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends ConsumerState<AskSheet> {
  final _sheet = GlobalKey<SendSheetState>();
  final _form = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.start);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final letters = widget.letters;
    return SendSheet(
      key: _sheet,
      title: widget.title,
      help: widget.help,
      button: widget.button,
      problem: () => _form.currentState!.validate() ? null : '',
      send: () => widget.send(ref, _text.text.trim()),
      child: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: TextFormField(
          controller: _text,
          autofocus: true,
          keyboardType: letters != null ? numberPad : TextInputType.text,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [if (letters != null) letters],
          maxLength: letters != null ? null : 60,
          style: Theme.of(context).textTheme.titleLarge,
          decoration: InputDecoration(labelText: widget.label, counterText: ''),
          onFieldSubmitted: (_) =>
              unawaited(_sheet.currentState!.submit()),
          validator: (text) => widget.check(text ?? ''),
        ),
      ),
    );
  }
}

/// Why something is called off: one of a few answers.
class ReasonSheet extends ConsumerStatefulWidget {
  const ReasonSheet({
    super.key,
    required this.title,
    required this.help,
    String? button,
    required this.reasons,
    required this.send,
  }) : button = button ?? title;

  final String title;
  final String help;
  final String button;
  final List<String> reasons;
  final Future<void> Function(WidgetRef ref, String reason) send;

  @override
  ConsumerState<ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends ConsumerState<ReasonSheet> {
  String? _reason;

  @override
  Widget build(BuildContext context) => SendSheet(
        title: widget.title,
        help: widget.help,
        button: widget.button,
        quiet: true,
        problem: () => _reason == null ? context.l10n.chooseReason : null,
        send: () => widget.send(ref, _reason!),
        child: ChoiceGrid<String>(
          values: widget.reasons,
          selected: _reason,
          nameOf: (reason) => reason,
          onSelected: (reason) => setState(() => _reason = reason),
        ),
      );
}
