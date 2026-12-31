import 'package:flutter/widgets.dart';

import '../../../core/network/action_key.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/interaction.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/utils/contact_launcher.dart';
import 'lead_words.dart';

enum LeadField { farmer, phone, place, acres, crop, otherCrop, when, ready, notes }

/// The answers about one lead, and what is still wrong with them.
class LeadForm {
  static const maxAcres = 10000;

  final text = {
    for (final field in const [
      LeadField.farmer,
      LeadField.phone,
      LeadField.place,
      LeadField.acres,
      LeadField.otherCrop,
      LeadField.notes,
    ])
      field: TextEditingController(),
  };

  String? crop;
  InteractionTimeline? when;
  InteractionStatus? ready;

  /// The same for every try, so a lead sent twice is saved once.
  String actionKey = newActionKey();

  String of(LeadField field) => text[field]!.text.trim();

  /// Fills in a lead that was saved before.
  void show(FarmerInteraction lead) {
    final known = leadCrops.contains(lead.currentCrop);
    text[LeadField.farmer]!.text = lead.farmerName;
    text[LeadField.phone]!.text = lead.phoneNumber;
    text[LeadField.place]!.text = lead.landLocation;
    text[LeadField.acres]!.text = plainAcres(lead.acres);
    text[LeadField.otherCrop]!.text = known ? '' : lead.currentCrop;
    text[LeadField.notes]!.text = lead.notes ?? '';
    crop = known ? lead.currentCrop : otherCrop;
    when = lead.plannedTimeline;
    ready = lead.status;
  }

  Map<String, dynamic> toJson() => {
        for (final MapEntry(key: field, value: controller) in text.entries)
          if (controller.text.trim().isNotEmpty)
            field.name: controller.text.trim(),
        if (crop != null) LeadField.crop.name: crop,
        if (when != null) LeadField.when.name: when!.name,
        if (ready != null) LeadField.ready.name: ready!.name,
      };

  void fill(Map<String, dynamic> json) {
    for (final MapEntry(key: field, value: controller) in text.entries) {
      controller.text = json[field.name] as String? ?? '';
    }
    crop = json[LeadField.crop.name] as String?;
    when = InteractionTimeline.values.asNameMap()[json[LeadField.when.name]];
    ready = InteractionStatus.values.asNameMap()[json[LeadField.ready.name]];
  }

  String? problem(LeadField field, AppLocalizations l10n) {
    switch (field) {
      case LeadField.farmer:
        return of(field).isEmpty ? l10n.enterFarmerName : null;
      case LeadField.phone:
        return ContactLauncher.digitsOnly(of(field)).length < 10
            ? l10n.enterValidMobile
            : null;
      case LeadField.place:
        return of(field).isEmpty ? l10n.enterLandPlace : null;
      case LeadField.acres:
        final acres = double.tryParse(of(field)) ?? 0;
        if (acres <= 0) return l10n.enterTotalAcres;
        return acres > maxAcres ? l10n.acresTooLarge(maxAcres) : null;
      case LeadField.crop:
        return crop == null ? l10n.selectACrop : null;
      case LeadField.otherCrop:
        return crop == otherCrop && of(field).isEmpty
            ? l10n.enterTheCropName
            : null;
      case LeadField.when:
        return when == null ? l10n.chooseOne : null;
      case LeadField.ready:
        return ready == null ? l10n.chooseOne : null;
      case LeadField.notes:
        return null;
    }
  }

  String get _cropName => crop == otherCrop ? of(LeadField.otherCrop) : crop!;

  CreateInteractionRequest toCreate() => CreateInteractionRequest(
        farmerName: of(LeadField.farmer),
        phoneNumber: of(LeadField.phone),
        landLocation: of(LeadField.place),
        acres: double.parse(of(LeadField.acres)),
        currentCrop: _cropName,
        plannedTimeline: when!,
        status: ready!,
        notes: of(LeadField.notes),
      );

  UpdateInteractionRequest toUpdate() => UpdateInteractionRequest(
        farmerName: of(LeadField.farmer),
        phoneNumber: of(LeadField.phone),
        landLocation: of(LeadField.place),
        acres: double.parse(of(LeadField.acres)),
        currentCrop: _cropName,
        plannedTimeline: when,
        status: ready,
        // Empty text removes a note.
        notes: of(LeadField.notes),
      );

  void dispose() {
    for (final controller in text.values) {
      controller.dispose();
    }
  }
}
