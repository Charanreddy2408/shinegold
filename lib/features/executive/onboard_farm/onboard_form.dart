import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/action_key.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/farm.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/utils/geo_area.dart';

/// Everything asked about a new farm, in the order it is asked.
enum FarmField {
  name(0),
  land(0),
  address(0),
  crop(1),
  harvestType(1),
  harvestDate(1),
  acres(1),
  plants(1),
  farmer(2),
  mobile(2),
  aadhaar(2),
  gender(2),
  age(2);

  const FarmField(this.step);

  final int step;
}

/// The answers so far, what is wrong with them, and how they are kept.
class OnboardForm {
  static const maxPhotos = 5;

  /// Matches the server's limit.
  static const maxAcres = 1000;

  final text = {
    for (final field in const [
      FarmField.name,
      FarmField.address,
      FarmField.crop,
      FarmField.acres,
      FarmField.plants,
      FarmField.farmer,
      FarmField.mobile,
      FarmField.aadhaar,
      FarmField.age,
    ])
      field: TextEditingController(),
  };

  List<LatLng> land = const [];
  HarvestType? harvestType;

  /// Starts empty, so a made-up date is never saved as the real one.
  DateTime? harvestDate;
  Gender? gender;
  final photos = <XFile>[];

  /// Photos already on the server. A retry sends only what is missing.
  final uploaded = <String, String>{};

  /// One key for one farm, however many times it is sent.
  String actionKey = newActionKey();

  String of(FarmField field) => text[field]!.text.trim();

  static String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');

  void dispose() {
    for (final controller in text.values) {
      controller.dispose();
    }
  }

  /// What is missing or wrong, in words that say how to put it right.
  String? problem(FarmField field, AppLocalizations l10n) {
    String? needed(String message) => of(field).isEmpty ? message : null;
    switch (field) {
      case FarmField.name:
        return needed(l10n.enterFarmName);
      case FarmField.land:
        if (land.length < 3) return l10n.pinFarmBoundaryMinimum3;
        return GeoArea.spanKm(land) > maxFarmKm
            ? l10n.boundaryTooLarge(maxFarmKm)
            : null;
      case FarmField.address:
        return null;
      case FarmField.crop:
        return needed(l10n.enterCropName);
      case FarmField.harvestType:
        return harvestType == null ? l10n.selectHarvestType : null;
      case FarmField.harvestDate:
        return harvestDate == null ? l10n.selectHarvestDate : null;
      case FarmField.acres:
        final acres = double.tryParse(of(field)) ?? 0;
        if (acres <= 0) return l10n.enterTotalAcres;
        return acres > maxAcres ? l10n.acresTooLarge(maxAcres) : null;
      case FarmField.plants:
        final plants = int.tryParse(of(field)) ?? 0;
        return plants < 1 ? l10n.enterNumberOfPlants : null;
      case FarmField.farmer:
        return needed(l10n.enterFarmerName);
      case FarmField.mobile:
        return _digits(of(field)).length < 10 ? l10n.enterValidMobile : null;
      case FarmField.aadhaar:
        return _digits(of(field)).length != 12
            ? l10n.enterValid12DigitAadhar
            : null;
      case FarmField.gender:
        return gender == null ? l10n.pleaseSelectGender : null;
      case FarmField.age:
        final age = int.tryParse(of(field)) ?? 0;
        return age < 1 || age > 120 ? l10n.enterValidFarmerAge : null;
    }
  }

  /// Only for a form with no [problem] left.
  OnboardFarmRequest toRequest() {
    final center = GeoArea.centroid(land);
    return OnboardFarmRequest(
      farmName: of(FarmField.name),
      location: of(FarmField.address),
      latitude: center.latitude,
      longitude: center.longitude,
      boundaryGeojson: GeoArea.toGeoJsonPolygon(land),
      crop: of(FarmField.crop),
      harvestDate: harvestDate!,
      harvestType: harvestType!.apiValue,
      totalAcres: double.parse(of(FarmField.acres)),
      plantCount: int.parse(of(FarmField.plants)),
      farmerName: of(FarmField.farmer),
      farmerMobile: of(FarmField.mobile),
      farmerGender: gender!,
      farmerAge: int.parse(of(FarmField.age)),
      farmerAadhar: _digits(of(FarmField.aadhaar)),
    );
  }

  /// The form as it is kept on the phone. Empty when nothing is filled in.
  ///
  /// The Aadhaar number is left out: it must not lie around in storage.
  Map<String, dynamic> toJson() {
    final words = {
      for (final MapEntry(key: field, value: controller) in text.entries)
        if (field != FarmField.aadhaar && controller.text.trim().isNotEmpty)
          field.name: controller.text,
    };
    final json = {
      if (words.isNotEmpty) 'text': words,
      if (land.isNotEmpty)
        'land': [
          for (final corner in land) [corner.latitude, corner.longitude],
        ],
      if (harvestType != null) 'harvest_type': harvestType!.name,
      if (harvestDate != null) 'harvest_date': harvestDate!.toIso8601String(),
      if (gender != null) FarmField.gender.name: gender!.name,
      if (photos.isNotEmpty) 'photo_paths': [for (final p in photos) p.path],
      if (uploaded.isNotEmpty) 'photo_urls': uploaded,
    };
    return json.isEmpty ? json : {...json, 'action_key': actionKey};
  }

  /// Puts a kept form back. Empty [json] clears everything.
  Future<void> fill(Map<String, dynamic> json) async {
    // Read back through text, so what comes in is never shared with the draft.
    final kept = jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
    final words = kept['text'] as Map<String, dynamic>? ?? const {};
    for (final MapEntry(key: field, value: controller) in text.entries) {
      controller.text = words[field.name] as String? ?? '';
    }
    land = [
      for (final [lat as num, lng as num]
          in (kept['land'] as List? ?? const []).cast<List<dynamic>>())
        LatLng(lat.toDouble(), lng.toDouble()),
    ];
    harvestType = HarvestType.values.asNameMap()[kept['harvest_type']];
    gender = Gender.values.asNameMap()[kept[FarmField.gender.name]];
    final date = DateTime.tryParse(kept['harvest_date'] as String? ?? '');
    harvestDate =
        date == null || date.isBefore(DateUtils.dateOnly(DateTime.now()))
            ? null
            : date;
    actionKey = kept['action_key'] as String? ?? newActionKey();
    uploaded
      ..clear()
      ..addAll((kept['photo_urls'] as Map? ?? const {}).cast());
    final found = <XFile>[];
    for (final path in (kept['photo_paths'] as List? ?? const []).cast<String>()) {
      // The phone may have cleared it away since.
      try {
        final file = XFile(path);
        if (await file.length() > 0) found.add(file);
      } catch (_) {}
    }
    photos
      ..clear()
      ..addAll(found);
  }
}
