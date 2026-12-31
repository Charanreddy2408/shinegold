import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farm.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/utils/farmer_login.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../../shared/widgets/shine_toast.dart';
import '../../../shared/widgets/ux_components.dart';
import '../../account/new_password_fields.dart';

/// Gives the farmer a login, or a new password when they forgot theirs. Both
/// are the same step: sit together, and let the farmer choose.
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
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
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
          .setFarmerPassword(widget.farm.id, _password.text);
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
    final farmer = widget.farm.farmer;
    return ShineSheetBody(
      title: l10n.farmerAppLogin,
      subtitle: l10n.farmerAppLoginHelp(
        [
          farmer.mobile.trim(),
          if (farmer.code != null) showFarmerId(farmer.code!),
        ].join(' / '),
      ),
      footer: ShinePrimaryButton(
        label: l10n.savePassword,
        isLoading: _busy,
        onPressed: _save,
      ),
      child: Form(
        key: _form,
        // What was wrong stops being red as soon as it is right.
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            FarmerPasswordField(controller: _password, onSubmitted: _save),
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
