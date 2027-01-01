import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/action_key.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/motion/rolling_number.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/utils/open_link.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/choice_row.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../../../shared/widgets/ux_components.dart';
import '../../../shared/widgets/saved_page.dart';

/// How much to pay: everything, unless the farmer wants to pay a part.
class PayScreen extends ConsumerStatefulWidget {
  const PayScreen({super.key});

  @override
  ConsumerState<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends ConsumerState<PayScreen> {
  /// Razorpay takes nothing smaller than one rupee.
  static const _least = 100;

  final _other = TextEditingController();
  bool _everything = true;
  bool _busy = false;
  String? _wrongAmount;
  String? _error;

  /// The same try, however often it is sent. A new amount is a new try.
  (int, String)? _try;

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  int? _amount(int toPay) => _everything ? toPay : paiseFrom(_other.text);

  Future<void> _pay(int toPay) async {
    final l10n = context.l10n;
    final amount = _amount(toPay);
    final wrong = amount == null || amount < _least
        ? l10n.enterAmountAtLeast(rupees(_least))
        : amount > toPay
            ? l10n.enterAmountAtMost(rupees(toPay))
            : null;
    setState(() {
      _wrongAmount = wrong;
      _error = null;
    });
    if (wrong != null || _busy) return;
    if (_try?.$1 != amount) _try = (amount!, newActionKey());
    setState(() => _busy = true);
    try {
      final payment = await ref
          .read(farmerAppProvider)
          .startPayment(amount!, actionKey: _try!.$2);
      if (!mounted) return;
      final page = payment.checkoutUrl;
      if (page != null) await openLink(context, page);
      if (!mounted) return;
      context.pushReplacement(AppRoutes.farmerPayment(payment.id));
    } catch (e) {
      if (!mounted) return;
      // Something was paid or ordered since this page was opened.
      final changed = errorStatus(e) == 400;
      if (changed) bumpAppRefresh(ref);
      setState(
        () => _error = changed ? context.l10n.amountChanged : formatApiError(e),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return SavedPage<FarmerBalance>(
      title: l10n.payShineGold,
      main: farmerBalanceProvider,
      empty: (_, balance) => balance.toPay == 0
          ? ShineEmptyState(
              icon: Icons.check_circle_rounded,
              title: l10n.nothingToPay,
              subtitle: balance.checking > 0
                  ? l10n.moneyBeingChecked(rupees(balance.checking))
                  : null,
            )
          : null,
      bottom: (_, balance) {
        if (balance.toPay == 0) return null;
        final amount = _amount(balance.toPay);
        return BottomAction(
          child: ShinePrimaryButton(
            label: amount == null || amount <= 0
                ? l10n.payNow
                : l10n.payAmount(rupees(amount)),
            isLoading: _busy,
            onPressed: () => _pay(balance.toPay),
          ),
        );
      },
      children: (context, balance) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.youNeedToPay, style: text.bodyLarge),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  rupees(balance.toPay),
                  style: text.displaySmall,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text(l10n.howMuchToPay, style: text.titleMedium),
              const SizedBox(height: AppSpacing.md),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    for (final everything in const [true, false])
                      Expanded(
                        child: ShineChoice(
                          label: everything
                              ? l10n.payEverything
                              : l10n.payAnotherAmount,
                          selected: _everything == everything,
                          onTap: () => setState(() {
                            _everything = everything;
                            _wrongAmount = null;
                          }),
                        ),
                      ),
                  ],
                ),
              ),
              if (!_everything) ...[
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _other,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: text.titleLarge,
                  decoration: InputDecoration(
                    labelText: l10n.amountInRupees,
                    prefixText: '₹ ',
                    errorText: _wrongAmount,
                    errorMaxLines: 3,
                  ),
                  onChanged: (_) => setState(() => _wrongAmount = null),
                  onSubmitted: (_) => _pay(balance.toPay),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  spacing: AppSpacing.md,
                  children: [
                    Expanded(
                      child: Text(l10n.stillToPay, style: text.bodyLarge),
                    ),
                    RollingNumber(
                      rupees(
                        balance.toPay -
                            (paiseFrom(_other.text) ?? 0)
                                .clamp(0, balance.toPay),
                      ),
                      style: text.titleLarge,
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              if (_error != null)
                FriendlyErrorBanner(
                  message: _error!,
                  icon: Icons.error_outline_rounded,
                )
              else
                Text(l10n.payPageHelp, style: text.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}
