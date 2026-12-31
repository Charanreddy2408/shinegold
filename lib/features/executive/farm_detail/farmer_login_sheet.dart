import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/ux_components.dart';
import '../../account/pin_field.dart';

/// Gives the farmer a login, or a new PIN when they forgot theirs. Both are
/// the same step: sit together, and let the farmer choose six numbers.
Future<void> showFarmerLoginSheet(BuildContext context, Farm farm) async {
  final done = await showShineSheetBody<bool>(
    context: context,
    builder: (_) => _FarmerLoginSheet(farm),
  );
  if (done == true && context.mounted) {
    showShineToast(
      context,
      context.l10n.farmerCanSignIn(farm.farmer.displayName),
    );
  }
}

class _FarmerLoginSheet extends ConsumerStatefulWidget {
  const _FarmerLoginSheet(this.farm);

  final Farm farm;

  @override
  ConsumerState<_FarmerLoginSheet> createState() => _FarmerLoginSheetState();
}

class _FarmerLoginSheetState extends ConsumerState<_FarmerLoginSheet> {
  final _form = GlobalKey<FormState>();
  final _pin = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(farmRepositoryProvider)
          .setFarmerPin(widget.farm.id, _pin.text);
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
    final l10n = context.l10n;
    return ShineSheetBody(
      title: l10n.farmerAppLogin,
      subtitle: l10n.farmerAppLoginHelp(widget.farm.farmer.mobile.trim()),
      footer: ShinePrimaryButton(
        label: l10n.savePin,
        isLoading: _busy,
        onPressed: _save,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            PinField(
              controller: _pin,
              label: l10n.newPin,
              hint: AutofillHints.newPassword,
              hidden: false,
              validator: (pin) => isEasyPin(pin!) ? l10n.pinTooEasy : null,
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
}
