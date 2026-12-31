import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/farmer_app.dart';
import '../../../shared/providers/app_refresh_provider.dart';
import '../../../shared/providers/farmer_data.dart';
import '../../../shared/utils/date_text.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/utils/money.dart';
import '../../../shared/utils/open_link.dart';
import '../../../shared/widgets/animated_loading.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/bottom_action.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_empty_state.dart';
import '../widgets/balance_card.dart';
import '../widgets/contact_card.dart';

/// How one payment stands, in plain words. Only the server says it is received;
/// coming back from the payment page proves nothing.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen>
    with WidgetsBindingObserver {
  static const _every = Duration(seconds: 4);

  FarmerPayment? _payment;
  Object? _error;
  bool _asking = false;
  Timer? _again;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_ask());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _again?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_ask());
    } else {
      _again?.cancel();
    }
  }

  Future<void> _ask() async {
    if (_asking) return;
    _again?.cancel();
    _asking = true;
    try {
      final payment = await ref.read(farmerAppProvider).getPayment(widget.id);
      if (!mounted) return;
      final waited = _payment?.status == PaymentStatus.created;
      setState(() {
        _payment = payment;
        _error = null;
      });
      if (waited && payment.status != PaymentStatus.created) {
        if (payment.status == PaymentStatus.paid) {
          unawaited(HapticFeedback.mediumImpact());
        }
        // The balance, the bills and the passbook have all changed.
        bumpAppRefresh(ref);
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      _asking = false;
    }
    if (mounted && (_payment?.status == PaymentStatus.created)) {
      _again = Timer(_every, _ask);
    }
  }

  void _done() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final payment = _payment;
    final page = payment?.checkoutUrl;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      bottomNavigationBar: payment == null
          ? null
          : BottomAction(
              child: switch (payment.status) {
                PaymentStatus.created when page != null => ShinePrimaryButton(
                    label: l10n.openPaymentPage,
                    onPressed: () => openLink(context, page),
                  ),
                // Quiet on purpose: calling comes before paying again.
                PaymentStatus.failed => ShineSecondaryButton(
                    label: l10n.payNow,
                    onPressed: () =>
                        context.pushReplacement(AppRoutes.farmerPay),
                  ),
                _ => ShinePrimaryButton(label: l10n.done, onPressed: _done),
              },
            ),
      body: AppBackground(
        header: PageHeader(
          title: l10n.payShineGold,
          leading: const BackButton(),
        ),
        child: payment == null
            ? (_error == null
                ? const ShineShimmer(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      child: SkeletonBone(
                        width: double.infinity,
                        height: 136,
                        radius: AppSpacing.radiusXl,
                      ),
                    ),
                  )
                : ShineEmptyState.error(
                    context: context,
                    message: formatApiError(_error!),
                    onRetry: _ask,
                  ))
            : _body(payment),
      ),
    );
  }

  Widget _body(FarmerPayment payment) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final paid = payment.status == PaymentStatus.paid;
    final failed = payment.status == PaymentStatus.failed;
    final (title, help) = switch (payment.status) {
      PaymentStatus.created => (
          l10n.waitingForPayment,
          l10n.waitingForPaymentHelp,
        ),
      PaymentStatus.underReview => (l10n.beingChecked, l10n.paymentCheckedHelp),
      PaymentStatus.paid => (l10n.paymentReceived, null),
      PaymentStatus.failed => (
          l10n.paymentNotReceived,
          l10n.paymentNotReceivedHelp,
        ),
    };
    final account = ref.watch(farmerAccountProvider).data;
    final office = account?.officeMobile ?? account?.executive?.mobile;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      children: [
        Semantics(
          liveRegion: true,
          child: SunCard(
            title: title,
            amount: rupees(payment.amount),
            rays: paid ? 12 : 0,
            totalRays: 12,
            ringLabel: title,
            icon: paid
                ? Icons.check_rounded
                : failed
                    ? Icons.close_rounded
                    : Icons.hourglass_bottom_rounded,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              if (help != null) Text(help, style: text.bodyLarge),
              if (_error != null)
                Text(formatApiError(_error!), style: text.bodyLarge),
              if (payment.status != PaymentStatus.created) ...[
                Text(shortDay(context, payment.at), style: text.bodyLarge),
                if (payment.reference != null)
                  SelectableText(
                    l10n.referenceNumber(payment.reference!),
                    style: text.bodyLarge,
                  ),
              ],
            ],
          ),
        ),
        if (failed && office != null)
          ContactCard(name: l10n.shineGoldOffice, mobile: office),
      ],
    );
  }
}
