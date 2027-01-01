import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/network/action_key.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/farm.dart';
import '../../data/models/farmer_app.dart';
import '../../shared/providers/farm_data.dart';
import '../../shared/providers/repository_providers.dart';
import '../../shared/providers/store_data.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/utils/number_input.dart';
import '../../shared/utils/photo_picker.dart';
import '../../shared/utils/sent_photos.dart';
import '../../shared/widgets/app_background.dart';
import '../../shared/widgets/choice_grid.dart';
import '../../shared/widgets/farm_picker.dart';
import '../../shared/widgets/photo_grid.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/step_form.dart';
import '../../shared/widgets/ux_components.dart';
import 'widgets/owes_line.dart';
import 'widgets/store_rows.dart';

/// A farmer paid outside the app: how much, how, and the number to find it by.
/// The office checks it before it counts.
class RecordPaymentScreen extends ConsumerStatefulWidget {
  const RecordPaymentScreen({super.key, this.farmId});

  final String? farmId;

  @override
  ConsumerState<RecordPaymentScreen> createState() =>
      _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends ConsumerState<RecordPaymentScreen> {
  late String? _farmId = widget.farmId;
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _photos = <XFile>[];
  final _sent = SentPhotos();
  final _actionKey = newActionKey();
  PaymentMethod? _method;
  bool _checked = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _lookUpFarmer();
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _lookUpFarmer() {
    final farmId = _farmId;
    if (farmId != null) {
      unawaited(ref.read(standingProvider(farmId).notifier).ensure());
    }
  }

  int get _paise => paiseFrom(_amount.text) ?? 0;
  bool get _needsNumber =>
      _method == PaymentMethod.bankDeposit || _method == PaymentMethod.upi;
  bool get _noNumber => _needsNumber && _reference.text.trim().length < 4;

  Future<void> _addPhoto() async {
    final photo = await PhotoPicker.pick(context);
    if (photo != null && mounted) setState(() => _photos.add(photo));
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _checked = true);
    final method = _method;
    if (_farmId == null || _paise <= 0 || method == null || _noNumber) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final proof = await _sent.send(
        ref.read(uploadServiceProvider),
        _photos,
        'payment_proof',
      );
      final reference = _reference.text.trim();
      await ref.read(storeProvider).recordPayment(
            _farmId!,
            amount: _paise,
            method: method,
            reference: _needsNumber && reference.isNotEmpty ? reference : null,
            proofUrl: proof.firstOrNull,
            actionKey: _actionKey,
          );
      if (!mounted) return;
      unawaited(HapticFeedback.mediumImpact());
      showShineToast(context, context.l10n.paymentWritten);
      context.pop();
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
    final farmId = _farmId;
    final standing =
        farmId == null ? null : ref.watch(standingProvider(farmId)).data;
    final farm = (ref.watch(farmsProvider).data ?? const <Farm>[])
        .where((farm) => farm.id == farmId)
        .firstOrNull;
    final missing = [
      farmId == null,
      _paise <= 0,
      _method == null,
      _noNumber,
    ].where((isMissing) => isMissing).length;
    return Scaffold(
      body: AppBackground(
        header: PageHeader(
          title: l10n.recordPayment,
          leading: const BackButton(),
        ),
        child: IgnorePointer(
          ignoring: _busy,
          child: StepPage(
            children: [
              SectionHeader(title: l10n.whichFarm, atTop: true),
              FarmPicker(
                farmId: farmId,
                onChosen: (id) {
                  setState(() => _farmId = id);
                  _lookUpFarmer();
                },
                fixed: widget.farmId != null,
                missing: _checked,
              ),
              if (farm != null && standing != null && standing.toPay > 0)
                OwesLine(name: farm.farmer.displayName, paise: standing.toPay),
              SectionHeader(title: l10n.howPaid),
              _sides(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [
                    ChoiceGrid<PaymentMethod>(
                      values: const [
                        PaymentMethod.upi,
                        PaymentMethod.bankDeposit,
                        PaymentMethod.other,
                      ],
                      selected: _method,
                      nameOf: (method) => paymentLook(l10n, method).$3,
                      onSelected: (method) => setState(() => _method = method),
                    ),
                    TextField(
                      controller: _amount,
                      keyboardType: numberPad,
                      inputFormatters: [amountLetters],
                      style: Theme.of(context).textTheme.headlineMedium,
                      decoration: InputDecoration(
                        labelText: l10n.amountInRupees,
                        prefixText: '₹ ',
                        errorText:
                            _checked && _paise <= 0 ? l10n.enterAmount : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    if (_needsNumber)
                      TextField(
                        controller: _reference,
                        maxLength: 60,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: l10n.bankReference,
                          counterText: '',
                          errorText: _checked && _noNumber
                              ? l10n.enterReference
                              : null,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                  ],
                ),
              ),
              SectionHeader(
                title: l10n.receiptPhoto,
                subtitle: l10n.receiptPhotoHelp,
              ),
              PhotoGrid(
                photos: _photos,
                max: 1,
                onAdd: () => unawaited(_addPhoto()),
                onRemove: (i) => setState(() => _photos.removeAt(i)),
              ),
              if (_error != null)
                _sides(
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: FriendlyErrorBanner(
                      message: _error!,
                      icon: Icons.error_outline_rounded,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: StepAction(
        label: l10n.recordPayment,
        busy: _busy,
        missing: _checked ? missing : 0,
        onPressed: () => unawaited(_save()),
      ),
    );
  }

  Widget _sides(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: child,
      );
}
