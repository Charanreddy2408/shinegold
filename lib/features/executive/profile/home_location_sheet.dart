import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/providers/auth_provider.dart';
import '../../../shared/providers/location_provider.dart';
import '../../../shared/utils/geocoding_service.dart';
import '../../../shared/utils/l10n_ext.dart';
import '../../../shared/widgets/address_autocomplete_field.dart';
import '../../../shared/widgets/farm_map_preview.dart';
import '../../../shared/widgets/shine_buttons.dart';
import '../../../shared/widgets/shine_sheet.dart';
import '../../../shared/widgets/ux_components.dart';

/// Sets where nearby farms are counted from. True once it is saved.
Future<bool?> showHomeLocationSheet(BuildContext context) =>
    showShineSheetBody<bool>(
      context: context,
      builder: (_) => const _HomeLocationSheet(),
    );

class _HomeLocationSheet extends ConsumerStatefulWidget {
  const _HomeLocationSheet();

  @override
  ConsumerState<_HomeLocationSheet> createState() => _HomeLocationSheetState();
}

class _HomeLocationSheetState extends ConsumerState<_HomeLocationSheet> {
  final _address = TextEditingController();
  LatLng? _place;
  bool _locating = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _address.text = user?.address ?? '';
    if (user?.homeLat != null && user?.homeLng != null) {
      _place = LatLng(user!.homeLat!, user.homeLng!);
    }
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _useHere() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    await ref.read(locationProvider.notifier).requestLocation();
    if (!mounted) return;
    final here = ref.read(locationProvider).position;
    if (here == null) {
      setState(() {
        _locating = false;
        _error = context.l10n.couldNotGetLocation;
      });
      return;
    }
    final place = LatLng(here.latitude, here.longitude);
    setState(() => _place = place);
    String? name;
    try {
      name = await GeocodingService(dio: ref.read(dioClientProvider).dio)
          .reverseGeocode(place);
    } catch (_) {
      // The place is known without its name.
    }
    if (!mounted) return;
    // An old address must not stay on a new place.
    _address.text = name ?? '';
    setState(() => _locating = false);
  }

  Future<void> _save() async {
    final place = _place;
    if (place == null) {
      setState(() => _error = context.l10n.choosePlaceFromList);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final address = _address.text.trim();
      await ref.read(authProvider.notifier).updateHomeLocation(
            homeLat: place.latitude,
            homeLng: place.longitude,
            address: address.isEmpty ? null : address,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = formatApiError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final place = _place;
    return ShineSheetBody(
      title: l10n.homeLocation,
      subtitle: l10n.usedForNearbyFarms,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.md,
        children: [
          if (_error != null)
            FriendlyErrorBanner(
              message: _error!,
              icon: Icons.error_outline_rounded,
            ),
          ShinePrimaryButton(
            label: l10n.saveLocation,
            isLoading: _saving,
            onPressed: _locating ? null : _save,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          ShineSecondaryButton(
            label: l10n.fetchCurrentLocation,
            icon: Icons.my_location_rounded,
            isLoading: _locating,
            onPressed: _useHere,
          ),
          AddressAutocompleteField(
            controller: _address,
            onTyped: () => setState(() => _place = null),
            onSelected: (chosen) => setState(() {
              _place = chosen.point;
              _error = null;
            }),
          ),
          if (place != null)
            FarmMapPreview(
              // A map keeps its first position, so a new place needs a new one.
              key: ValueKey(place),
              latitude: place.latitude,
              longitude: place.longitude,
              height: 140,
            ),
        ],
      ),
    );
  }
}
