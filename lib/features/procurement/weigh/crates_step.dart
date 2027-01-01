import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/motion/grow_in.dart';
import '../../../shared/utils/cramped.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/number_input.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/widgets/farm_row.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_card.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../widgets/pickup_words.dart';
import '../widgets/truck_load.dart';
import '../widgets/weigh_dial.dart';
import 'weigh_answers.dart';

/// Crate after crate: type what the scale says, tap once, and it stands on the
/// truck. The field stays open for the next one.
class CratesStep extends StatefulWidget {
  const CratesStep({
    super.key,
    required this.answers,
    required this.expectedKg,
    required this.missing,
    required this.onChanged,
  });

  final WeighAnswers answers;
  final double expectedKg;

  /// "Next" was tapped without a crate.
  final bool missing;
  final VoidCallback onChanged;

  @override
  State<CratesStep> createState() => _CratesStepState();
}

class _CratesStepState extends State<CratesStep> {
  final _gross = TextEditingController();
  late final _tare = TextEditingController(text: kilos(widget.answers.tare));
  final _grossFocus = FocusNode();
  bool _tooLight = false;

  /// How many rows stood there already. Only a crate after them opens up.
  late int _known = widget.answers.crates.length;

  @override
  void dispose() {
    _gross.dispose();
    _tare.dispose();
    _grossFocus.dispose();
    super.dispose();
  }

  void _add() {
    final gross = weightFrom(_gross.text) ?? 0;
    if (gross <= widget.answers.tare) {
      setState(() => _tooLight = true);
      _grossFocus.requestFocus();
      return;
    }
    HapticFeedback.lightImpact();
    _known = widget.answers.crates.length;
    widget.answers.addCrate(gross);
    _gross.clear();
    _grossFocus.requestFocus();
    setState(() => _tooLight = false);
    widget.onChanged();
  }

  void _remove(int index) {
    final crate = widget.answers.removeCrate(index);
    _known = widget.answers.crates.length;
    widget.onChanged();
    showShineToast(
      context,
      context.l10n.crateRemoved,
      onUndo: () {
        if (!mounted) return;
        widget.answers.insertCrate(index, crate);
        widget.onChanged();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final crates = widget.answers.crates;
    final typed = weightFrom(_gross.text) ?? 0;
    final error = _tooLight
        ? (typed == 0 ? l10n.enterWeight : l10n.crateTooLight)
        : widget.missing && crates.isEmpty
            ? l10n.weighFirst
            : null;

    final gross = TextField(
      controller: _gross,
      focusNode: _grossFocus,
      keyboardType: numberPad,
      inputFormatters: [weightLetters],
      textInputAction: TextInputAction.done,
      // The button below stays in sight above the keyboard.
      scrollPadding: const EdgeInsets.fromLTRB(24, 24, 24, 104),
      style: text.headlineMedium,
      decoration: InputDecoration(labelText: l10n.withCrop),
      onChanged: (typed) {
        widget.answers.typed = weightFrom(typed) ?? 0;
        setState(() => _tooLight = false);
      },
      onEditingComplete: _add,
    );
    final tare = TextField(
      controller: _tare,
      keyboardType: numberPad,
      inputFormatters: [weightLetters],
      scrollPadding: const EdgeInsets.fromLTRB(24, 24, 24, 104),
      style: text.headlineMedium,
      decoration: InputDecoration(labelText: l10n.emptyCrate),
      onChanged: (typed) {
        widget.answers.tare = weightFrom(typed) ?? 0;
        setState(() => _tooLight = false);
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: TruckLoad(
            crates: crates.length,
            expected: cratesFor(widget.expectedKg),
            height: isCramped(context) ? 88 : 104,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: ShineCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                WeighDial(
                  kg: typed > 0 ? typed : widget.answers.netKg,
                  caption: typed > 0 ? l10n.onTheScale : l10n.cropSoFar,
                ),
                if (isCramped(context)) ...[
                  gross,
                  tare,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.lg,
                    children: [Expanded(child: gross), Expanded(child: tare)],
                  ),
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: text.labelLarge?.copyWith(color: AppColors.error),
                    ),
                  ),
                ShineSecondaryButton(
                  label: l10n.addCrate,
                  icon: Icons.add_rounded,
                  onPressed: _add,
                ),
              ],
            ),
          ),
        ),
        if (crates.isNotEmpty) ...[
          SectionHeader(title: l10n.cratesOnTruck(crates.length)),
          RowGroup(
            indent: AppSpacing.lg,
            children: [
              // The last one first: that is the one typed wrongly.
              for (var i = crates.length - 1; i >= 0; i--)
                GrowIn(
                  key: ValueKey(i),
                  isNew: i >= _known,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.xs,
                      AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.crateNumber(i + 1),
                                style: text.titleSmall,
                              ),
                              Text(
                                '${kilos(crates[i].gross)} − '
                                '${kilos(crates[i].tare)}',
                                style: text.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          l10n.kgAmount(
                            kilos((crates[i].net * 100).round() / 100),
                          ),
                          style: text.titleMedium,
                        ),
                        IconButton(
                          onPressed: () => _remove(i),
                          tooltip: l10n.removeCrate(i + 1),
                          icon: const Icon(Icons.close_rounded),
                          color: AppColors.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
