import 'mobile_number.dart';

/// What a farmer signs in with, however it was typed: ten digits are a mobile
/// number, four to eight are a farmer ID. Null when it is neither.
///
/// Farmer IDs are `SG` and digits, so the number pad is enough for both.
String? farmerLogin(String typed) {
  final mobile = tenDigitMobile(typed);
  if (mobile != null) return mobile;
  final digits = typed.replaceAll(RegExp(r'\D'), '');
  return digits.length >= 4 && digits.length <= 8 ? 'SG$digits' : null;
}

/// `SG104233` as people read it: `SG-104233`.
String showFarmerId(String id) =>
    id.startsWith('SG') && !id.contains('-') ? 'SG-${id.substring(2)}' : id;
