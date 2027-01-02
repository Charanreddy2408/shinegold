import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/executive.dart';
import '../../../shared/providers/admin_data.dart';
import '../../../shared/providers/repository_providers.dart';
import '../../../shared/utils/geocoding_service.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/address_autocomplete_field.dart';
import '../../../shared/widgets/admin_ui.dart';
import '../../../shared/widgets/farm_map_preview.dart';
import '../../../shared/widgets/shine_toast.dart';

/// Creates an executive. Returns them with their new employee ID, or null.
Future<Executive?> showAddExecutiveSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = context.l10n;
  final name = TextEditingController();
  final mobile = TextEditingController();
  final address = TextEditingController();
  final pincode = TextEditingController();
  final password = TextEditingController();
  final home = ValueNotifier<LatLng?>(null);
  final geocoder = GeocodingService(dio: ref.read(dioClientProvider).dio);
  Executive? created;

  // A PIN code typed by hand can move the home as much as the address can.
  // One filled in by a chosen place arrives together with that place.
  var pinSeen = '';
  void onPin() {
    if (pincode.text == pinSeen) return;
    pinSeen = pincode.text;
    if (!address.text.contains(pinSeen)) home.value = null;
  }

  pincode.addListener(onPin);

  await showAdminFormSheet(
    context: context,
    title: l10n.addExecutive,
    subtitle: null,
    submitLabel: l10n.createExecutive,
    fields: [
      AdminFormField(
        controller: name,
        label: l10n.fullName,
        icon: Icons.person_outline_rounded,
        textInputAction: TextInputAction.next,
        validator: (v) =>
            (v?.trim() ?? '').isEmpty ? l10n.fullNameRequired : null,
      ),
      AdminFormField(
        controller: mobile,
        label: l10n.mobileNumber,
        icon: Icons.phone_rounded,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        hint: l10n.tenDigitMobile,
        validator: (v) {
          if ((v?.trim() ?? '').isEmpty) return l10n.mobileNumberRequired;
          return _digits(v!).length < 10 ? l10n.enterValidMobileNumber : null;
        },
      ),
      AddressAutocompleteField(
        controller: address,
        pincodeController: pincode,
        label: l10n.address,
        validator: (v) {
          final text = v?.trim() ?? '';
          if (text.isEmpty) return l10n.addressRequired;
          if (text.length < 8) return l10n.enterFullerAddress;
          final words =
              text.split(RegExp(r'[\s,]+')).where((word) => word.length > 1);
          return words.length < 2 ? l10n.includeLocalityCity : null;
        },
        onTyped: () => home.value = null,
        onSelected: (place) => home.value = place.point,
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFormField(
            controller: pincode,
            label: l10n.pincode,
            icon: Icons.markunread_mailbox_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            validator: (v) {
              final pin = v?.trim() ?? '';
              if (pin.isEmpty) return l10n.pinCodeRequired;
              if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
                return l10n.enterValid6DigitPin;
              }
              return RegExp('^[1-8]').hasMatch(pin)
                  ? null
                  : l10n.enterValidIndianPin;
            },
          ),
          ValueListenableBuilder(
            valueListenable: home,
            builder: (context, place, _) => place == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.sm,
                      children: [
                        Text(
                          l10n.homeLocation,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        FarmMapPreview(
                          // A map keeps its first position, so a new place needs a
                          // new one.
                          key: ValueKey(place),
                          latitude: place.latitude,
                          longitude: place.longitude,
                          height: 136,
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
      AdminFormField(
        controller: password,
        label: l10n.password,
        icon: Icons.lock_outline_rounded,
        obscureText: true,
        hint: l10n.atLeast6Characters,
        validator: (v) {
          if ((v ?? '').trim().isEmpty) return l10n.passwordRequired;
          return v!.length < 6 ? l10n.passwordMustBe6Chars : null;
        },
      ),
    ],
    onSubmit: () async {
      final place = home.value;
      if (place == null) {
        home.value = await _findHome(
          geocoder,
          address.text.trim(),
          pincode.text.trim(),
        );
        // Nearby farms are counted from here, so a guess is shown first.
        throw Exception(
          home.value == null ? l10n.homeNotFound : l10n.checkHomeOnMap,
        );
      }
      final digits = _digits(mobile.text);
      created = await ref.read(executiveRepositoryProvider).create(
            CreateExecutiveRequest(
              name: name.text.trim(),
              mobile: digits.substring(digits.length - 10),
              password: password.text,
              address: '${address.text.trim()}, ${pincode.text.trim()}',
              homeLat: place.latitude,
              homeLng: place.longitude,
            ),
          );
    },
  );

  pincode.removeListener(onPin);
  disposeSheetControllers([name, mobile, address, pincode, password]);
  return created;
}

String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');

/// Tries the whole address first, then less and less of it.
Future<LatLng?> _findHome(
  GeocodingService geocoder,
  String address,
  String pincode,
) async {
  // House numbers are not on the map, and only get in the way.
  final area = address
      .replaceAll(
        RegExp(r'\b(plot|house|flat|door|no\.?|#)\s*\d+\b',
            caseSensitive: false),
        '',
      )
      .replaceAll(RegExp(r'\s{2,}'), ' ')
      .trim();
  final parts = [
    for (final part in address.split(RegExp(r'[,\-]')))
      if (part.trim().length > 2) part.trim(),
  ];
  final tries = {
    '$address, $pincode, India',
    '$pincode, India',
    if (area.isNotEmpty) '$area, $pincode, India',
    if (parts.isNotEmpty)
      '${parts.skip(parts.length > 2 ? parts.length - 2 : 0).join(', ')}, India',
  };
  for (final query in tries) {
    final found = await geocoder.search(query);
    if (found.isNotEmpty) return found.first.point;
  }
  return null;
}

/// The sheet, and what follows it: the list is asked for again, and the admin
/// is told what to pass on.
Future<void> addExecutive(BuildContext context, WidgetRef ref) async {
  final created = await showAddExecutiveSheet(context, ref);
  if (created == null || !context.mounted) return;
  unawaited(ref.read(teamProvider.notifier).refresh());
  unawaited(ref.read(adminStatsProvider.notifier).refresh());
  final l10n = context.l10n;
  showShineToast(
    context,
    created.employeeId.isEmpty
        ? l10n.executiveCreated
        : l10n.shareIdAndPassword(created.employeeId),
  );
}
