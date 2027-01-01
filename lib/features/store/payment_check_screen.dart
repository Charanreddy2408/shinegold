import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/farmer_app.dart';
import '../../data/models/store.dart';
import '../../shared/motion/slide_to_confirm.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/store_data.dart';
import '../../shared/utils/date_text.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/call_button.dart';
import '../../shared/widgets/farm_row.dart';
import '../../shared/widgets/icon_swap.dart';
import '../../shared/widgets/money_row.dart';
import '../../shared/widgets/photo_gallery.dart';
import '../../shared/widgets/saved_page.dart';
import '../../shared/widgets/send_sheet.dart';
import '../../shared/widgets/shine_empty_state.dart';
import '../../shared/widgets/shine_image.dart';
import '../../shared/widgets/shine_toast.dart';
import '../../shared/widgets/status_chip.dart';
import 'widgets/store_rows.dart';

/// Did this money arrive? Everything needed to find it in the bank, and the
/// answer.
class PaymentCheckScreen extends ConsumerWidget {
  const PaymentCheckScreen({super.key, required this.id});

  final String id;

  StaffPayment? _find(List<StaffPayment> payments) =>
      payments.where((payment) => payment.id == id).firstOrNull;

  Future<bool> _received(
    BuildContext context,
    WidgetRef ref,
    StaffPayment payment,
  ) async {
    try {
      await ref.read(storeProvider).check(payment, good: true);
      return true;
    } catch (e) {
      if (context.mounted) {
        showShineToast(context, formatApiError(e), isError: true);
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final me = ref.watch(currentUserProvider)?.id;
    return SavedPage<List<StaffPayment>>(
      title: l10n.paymentShort,
      main: staffPaymentsProvider,
      notYet: l10n.storeNotOn,
      empty: (_, payments) => _find(payments) == null
          ? ShineEmptyState(
              icon: Icons.payments_rounded,
              title: l10n.notHereAnyMore,
            )
          : null,
      bottom: (_, payments) {
        final payment = _find(payments);
        return payment == null
            ? null
            : SlideAction(
                show: payment.toCheck && payment.writtenById != me,
                label: l10n.moneyArrived,
                onConfirmed: () => _received(context, ref, payment),
              );
      },
      children: (_, payments) => _content(context, ref, _find(payments)!, me),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    StaffPayment payment,
    String? me,
  ) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final bill = payment.payment;
    final (icon, color, method) = paymentLook(l10n, bill.method);
    final proof = payment.proofUrl;
    final isMine = payment.writtenById == me;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            if (payment.toCheck)
              Text(l10n.didMoneyArrive, style: text.titleLarge),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(rupees(bill.amount), style: text.displayMedium),
            ),
            switch (bill.status) {
              PaymentStatus.paid => ShineTag(
                  label: l10n.receivedLabel,
                  tone: ShineTone.done,
                  icon: Icons.check_circle_rounded,
                ),
              PaymentStatus.failed => ShineTag(
                  label: l10n.notReceivedLabel,
                  icon: Icons.cancel_rounded,
                ),
              _ => ShineTag(
                  label: l10n.toCheck,
                  tone: ShineTone.waiting,
                  icon: Icons.schedule_rounded,
                ),
            },
            if (payment.toCheck)
              Text(
                isMine ? l10n.notYourOwn : l10n.lookInBank,
                style: text.bodyLarge,
              )
            else if (payment.rejectReason != null)
              Text(payment.rejectReason!, style: text.bodyLarge),
          ],
        ),
      ),
      RowGroup(
        children: [
          MoneyRow(
            icon: icon,
            color: color,
            title: method,
            line: shortDay(context, bill.at),
          ),
          if (bill.reference != null) _Reference(bill.reference!),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            title: Text(payment.farmerName, style: text.titleMedium),
            subtitle: payment.writtenBy == null
                ? null
                : Text(l10n.writtenByName(payment.writtenBy!)),
            trailing: payment.farmerMobile.isEmpty
                ? null
                : CallButton(
                    name: payment.farmerName,
                    phone: payment.farmerMobile,
                  ),
          ),
        ],
      ),
      if (proof != null) ...[
        SectionHeader(title: l10n.receiptPhoto),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: GestureDetector(
            onTap: () => showPhotoGallery(context, urls: [proof]),
            child: ShineImage(
              url: proof,
              height: 260,
              width: double.infinity,
              radius: AppSpacing.radiusLg,
              semanticLabel: l10n.receiptPhoto,
            ),
          ),
        ),
      ],
      if (payment.toCheck && !isMine)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => unawaited(
              openSendSheet(
                context,
                ReasonSheet(
                  title: l10n.whyNotReceived,
                  help: l10n.whyNotReceivedHelp,
                  button: l10n.moneyNotArrived,
                  reasons: [
                    l10n.reasonNotInBank,
                    l10n.reasonWrongAmount,
                    l10n.reasonTwice,
                  ],
                  send: (ref, reason) => ref
                      .read(storeProvider)
                      .check(payment, good: false, reason: reason),
                ),
                done: l10n.markedNotReceived,
              ),
            ),
            child: Text(l10n.moneyNotArrived),
          ),
        ),
    ];
  }
}

/// The bank's number, to be looked for in the statement.
class _Reference extends StatefulWidget {
  const _Reference(this.number);

  final String number;

  @override
  State<_Reference> createState() => _ReferenceState();
}

class _ReferenceState extends State<_Reference> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.number));
    if (!mounted) return;
    setState(() => _copied = true);
    showShineToast(context, context.l10n.numberCopied);
  }

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        title: Text(
          widget.number,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        subtitle: Text(context.l10n.bankReference),
        trailing: IconButton(
          tooltip: context.l10n.copyNumber,
          onPressed: _copy,
          icon: IconSwap.icon(
            _copied ? Icons.check_rounded : Icons.copy_rounded,
            color: AppColors.leaf,
          ),
        ),
      );
}
