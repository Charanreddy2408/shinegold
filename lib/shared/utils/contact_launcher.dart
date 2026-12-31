import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../shared/utils/l10n_ext.dart';
import '../../core/theme/app_spacing.dart';
import '../widgets/quick_action.dart';
import '../widgets/shine_toast.dart';

/// Opens phone dialer / WhatsApp for farmer contact numbers.
class ContactLauncher {
  ContactLauncher._();

  static String digitsOnly(String raw) =>
      raw.replaceAll(RegExp(r'\D'), '');

  /// India-friendly WhatsApp target: keeps country code if present, else 91.
  static String whatsappNumber(String raw) {
    var digits = digitsOnly(raw);
    if (digits.isEmpty) return '';
    if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }
    if (digits.length == 10) return '91$digits';
    return digits;
  }

  static Future<bool> call(String mobile) async {
    final digits = digitsOnly(mobile);
    if (digits.isEmpty) return false;
    final uri = Uri(scheme: 'tel', path: digits);
    try {
      return await launchUrl(uri);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openWhatsApp(String mobile, {String? message}) async {
    final number = whatsappNumber(mobile);
    if (number.isEmpty) return false;
    // Written out by hand: `Uri` turns spaces into plus signs, and WhatsApp
    // shows those on some phones.
    final text = message == null || message.trim().isEmpty
        ? null
        : Uri.encodeComponent(message.trim());
    final uri = Uri.parse(
      'https://wa.me/$number${text == null ? '' : '?text=$text'}',
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Fallback: try whatsapp:// scheme on some devices.
      final alt = Uri.parse(
        'whatsapp://send?phone=$number${text == null ? '' : '&text=$text'}',
      );
      try {
        return await launchUrl(alt, mode: LaunchMode.externalApplication);
      } catch (_) {
        return false;
      }
    }
  }

  static Future<void> callOrSnack(BuildContext context, String mobile) async {
    final ok = await call(mobile);
    if (!ok && context.mounted) {
      showShineToast(
        context,
        context.l10n.phoneAppNotOpened(mobile),
        isError: true,
      );
    }
  }

  static Future<void> whatsappOrSnack(
    BuildContext context,
    String mobile, {
    String? message,
  }) async {
    final ok = await openWhatsApp(mobile, message: message);
    if (!ok && context.mounted) {
      showShineToast(context, context.l10n.whatsAppNotOpened, isError: true);
    }
  }
}

/// Call and WhatsApp side by side, for a farmer in a list.
class FarmerContactActions extends StatelessWidget {
  const FarmerContactActions({
    super.key,
    required this.mobile,
    this.farmerName = '',
    this.extra = const [],
  });

  final String mobile;
  final String farmerName;

  /// Other things to do with this farm, such as directions.
  final List<QuickAction> extra;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = farmerName.trim();
    final actions = [
      if (mobile.trim().isNotEmpty) ...[
        QuickAction(
          icon: Icons.call_rounded,
          label: l10n.call,
          onTap: () => ContactLauncher.callOrSnack(context, mobile),
        ),
        QuickAction(
          icon: Icons.chat_rounded,
          label: l10n.whatsapp,
          onTap: () => ContactLauncher.whatsappOrSnack(
            context,
            mobile,
            message: name.isEmpty ? null : l10n.farmerGreeting(name),
          ),
        ),
      ],
      ...extra,
    ];
    if (actions.isEmpty) return const SizedBox.shrink();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [for (final action in actions) Expanded(child: action)],
      ),
    );
  }
}
