import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_client.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/async_ui.dart';
import '../utils/geocoding_service.dart';
import '../utils/l10n_ext.dart';
import 'place_results.dart';

/// An address with matching places under it while typing. Choosing one fills
/// the address, and the PIN code when there is a field for it.
class AddressAutocompleteField extends ConsumerStatefulWidget {
  const AddressAutocompleteField({
    super.key,
    required this.controller,
    this.pincodeController,
    this.label,
    this.validator,
    this.onSelected,
    this.onTyped,
  });

  final TextEditingController controller;
  final TextEditingController? pincodeController;
  final String? label;
  final String? Function(String?)? validator;
  final ValueChanged<GeocodingResult>? onSelected;

  /// The text was changed by hand, so a place chosen before no longer counts.
  final VoidCallback? onTyped;

  @override
  ConsumerState<AddressAutocompleteField> createState() =>
      _AddressAutocompleteFieldState();
}

class _AddressAutocompleteFieldState
    extends ConsumerState<AddressAutocompleteField> {
  static final _pin = RegExp(r'\b([1-8]\d{5})\b');

  final _debounce = Debouncer();
  Future<List<GeocodingResult>>? _places;

  @override
  void dispose() {
    _debounce.dispose();
    super.dispose();
  }

  void _onTyped(String text) {
    widget.onTyped?.call();
    _debounce.cancel();
    if (text.trim().length < 2) {
      if (_places != null) setState(() => _places = null);
      return;
    }
    _debounce.run(_search);
  }

  void _search() {
    _debounce.cancel();
    final query = widget.controller.text.trim();
    if (!mounted || query.length < 2) return;
    final places =
        GeocodingService(dio: ref.read(dioClientProvider).dio).search(query);
    // The list shows the problem; without this it is also reported as a crash.
    unawaited(places.then<void>((_) {}, onError: (_) {}));
    setState(() => _places = places);
  }

  void _choose(GeocodingResult place) {
    widget.controller.text = place.displayName;
    final pin = _pin.firstMatch(place.displayName)?.group(1);
    if (pin != null) widget.pincodeController?.text = pin;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _places = null);
    widget.onSelected?.call(place);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        TextFormField(
          controller: widget.controller,
          validator: widget.validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          textInputAction: TextInputAction.search,
          textCapitalization: TextCapitalization.words,
          minLines: 1,
          maxLines: 3,
          keyboardType: TextInputType.streetAddress,
          onChanged: _onTyped,
          onFieldSubmitted: (_) => _search(),
          decoration: InputDecoration(
            labelText: widget.label ?? l10n.address,
            hintText: l10n.searchVillageDistrict,
            errorMaxLines: 3,
            prefixIcon: const Icon(Icons.place_outlined),
          ),
        ),
        if (_places != null)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: PlaceResults(
              places: _places!,
              onChosen: _choose,
              nothingFound: l10n.noMatchingPlaces,
              failed: l10n.couldNotLoadSuggestions,
            ),
          ),
      ],
    );
  }
}
