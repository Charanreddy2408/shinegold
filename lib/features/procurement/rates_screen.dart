import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../data/models/pickup.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/procurement_data.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/bottom_action.dart';
import '../../shared/widgets/quiet_refresh.dart';
import '../../shared/widgets/saved_notice.dart';
import '../../shared/widgets/shine_buttons.dart';
import '../../shared/widgets/shine_card.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_sheet.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/sun_loader.dart';
import '../../shared/widgets/ux_components.dart';

/// The board at the store: every crop with its price for each grade. The
/// office changes it, everybody else reads it.
class RatesScreen extends ConsumerStatefulWidget {
  const RatesScreen({super.key});

  @override
  ConsumerState<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends ConsumerState<RatesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(cropRatesProvider.notifier).ensure());
    });
  }

  Future<void> _refresh() => ref.read(cropRatesProvider.notifier).refresh();

  Future<void> _edit([CropRate? rate]) async {
    final crop = await showShineSheetBody<String>(
      context: context,
      builder: (_) => _RateSheet(rate),
    );
    if (crop != null && mounted) {
      showShineToast(context, context.l10n.rateSaved(crop));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = ref.watch(cropRatesProvider);
    final mayEdit = ref.watch(userRoleProvider) == UserRole.superAdmin;
    final rates = saved.data;
    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          title: l10n.ratesTitle,
          leading: const BackButton(),
        ),
        child: rates == null
            ? saved.isFirstLoad
                ? const Center(child: SunLoader())
                : ShineEmptyState.error(
                    context: context,
                    message: formatApiError(saved.error!),
                    error: saved.error,
                    onRetry: _refresh,
                  )
            : rates.isEmpty
                ? ShineEmptyState(
                    icon: Icons.sell_rounded,
                    title: l10n.noRates,
                    subtitle: l10n.noRatesHelp,
                  )
                : QuietRefresh(
                    onRefresh: _refresh,
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        SavedNotice(saved: saved, onRetry: _refresh),
                        for (final rate in rates)
                          Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.lg),
                            child: _RateCard(
                              rate,
                              onTap: mayEdit ? () => _edit(rate) : null,
                            ),
                          ),
                      ],
                    ),
                  ),
      ),
      bottomNavigationBar: mayEdit && rates != null
          ? BottomAction(
              child: ShinePrimaryButton(
                label: l10n.addCropRate,
                icon: Icons.add_rounded,
                onPressed: _edit,
              ),
            )
          : null,
    );
  }
}

class _RateCard extends StatelessWidget {
  const _RateCard(this.rate, {this.onTap});

  final CropRate rate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return ShineCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          Row(
            children: [
              Expanded(child: Text(rate.crop, style: text.titleLarge)),
              if (onTap != null)
                const Icon(
                  Icons.edit_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
            ],
          ),
          Row(
            children: [
              for (final grade in CropGrade.values)
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.gradeName(grade.letter),
                          style: text.bodyMedium,
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            rate.of(grade) == 0 ? '-' : rupees(rate.of(grade)),
                            style: text.headlineMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RateSheet extends ConsumerStatefulWidget {
  const _RateSheet(this.rate);

  final CropRate? rate;

  @override
  ConsumerState<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends ConsumerState<_RateSheet> {
  final _form = GlobalKey<FormState>();
  late final _crop = TextEditingController(text: widget.rate?.crop);
  late final _prices = {
    for (final grade in CropGrade.values)
      grade: TextEditingController(
        text: switch (widget.rate?.of(grade) ?? 0) {
          0 => '',
          final paise => rupees(paise).replaceAll(RegExp('[₹,]'), ''),
        },
      ),
  };
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _crop.dispose();
    for (final price in _prices.values) {
      price.dispose();
    }
    super.dispose();
  }

  int _paise(CropGrade grade) => paiseFrom(_prices[grade]!.text) ?? 0;

  String? _problem(CropGrade grade) {
    final l10n = context.l10n;
    if (_paise(grade) <= 0) return l10n.enterRate;
    final better = grade.index - 1;
    return better >= 0 && _paise(CropGrade.values[better]) < _paise(grade)
        ? l10n.rateOrder
        : null;
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final crop = _crop.text.trim();
    try {
      await ref.read(procurementProvider).setRate(
            CropRate(
              crop: crop,
              paise: {for (final g in CropGrade.values) g: _paise(g)},
            ),
          );
      if (mounted) Navigator.of(context).pop(crop);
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
    final l10n = context.l10n;
    return ShineSheetBody(
      title: widget.rate?.crop ?? l10n.addCropRate,
      subtitle: l10n.rateHelp,
      footer: ShinePrimaryButton(
        label: l10n.saveRate,
        isLoading: _busy,
        onPressed: _save,
      ),
      child: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            if (widget.rate == null)
              TextFormField(
                controller: _crop,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                maxLength: 80,
                decoration: InputDecoration(
                  labelText: l10n.cropInput,
                  counterText: '',
                ),
                validator: (text) =>
                    (text ?? '').trim().isEmpty ? l10n.enterCropName : null,
              ),
            for (final grade in CropGrade.values)
              TextFormField(
                controller: _prices[grade],
                keyboardType: _moneyKeyboard,
                textInputAction: grade == CropGrade.c
                    ? TextInputAction.done
                    : TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'^\d{0,5}(\.\d{0,2})?'),
                  ),
                ],
                decoration: InputDecoration(
                  labelText: l10n.gradeName(grade.letter),
                  prefixText: '₹ ',
                  errorMaxLines: 2,
                ),
                onFieldSubmitted: (_) {
                  if (grade == CropGrade.c) unawaited(_save());
                },
                validator: (_) => _problem(grade),
              ),
            if (_error != null)
              FriendlyErrorBanner(
                message: _error!,
                icon: Icons.error_outline_rounded,
              ),
          ],
        ),
      ),
    );
  }

  static const _moneyKeyboard = TextInputType.numberWithOptions(decimal: true);
}
