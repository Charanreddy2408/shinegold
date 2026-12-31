import '../../../data/models/interaction.dart';
import '../../../l10n/app_localizations.dart';

/// Crops are stored and sent in English; only what is read is translated.
const leadCrops = [
  'Cotton',
  'Paddy',
  'Wheat',
  'Maize',
  'Groundnut',
  'Sugarcane',
  'Chilli',
  'Turmeric',
  'Vegetables',
  'Millets',
  otherCrop,
];

const otherCrop = 'Other';

String leadCropName(AppLocalizations l10n, String crop) => switch (crop) {
      'Cotton' => l10n.cropCotton,
      'Paddy' => l10n.cropPaddy,
      'Wheat' => l10n.cropWheat,
      'Maize' => l10n.cropMaize,
      'Groundnut' => l10n.cropGroundnut,
      'Sugarcane' => l10n.cropSugarcane,
      'Chilli' => l10n.cropChilli,
      'Turmeric' => l10n.cropTurmeric,
      'Vegetables' => l10n.cropVegetables,
      'Millets' => l10n.cropMillets,
      otherCrop => l10n.other,
      _ => crop,
    };

/// Acres as the farmer said them: `4`, `2.5`.
String plainAcres(double acres) =>
    acres.toString().replaceFirst(RegExp(r'\.0$'), '');

/// How big the land is and what grows there.
String leadLand(AppLocalizations l10n, FarmerInteraction lead) => [
      l10n.acresLabel(plainAcres(lead.acres)),
      leadCropName(l10n, lead.currentCrop),
    ].where((part) => part.trim().isNotEmpty).join(' · ');
