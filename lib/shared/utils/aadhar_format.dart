/// Hides all but the last 4 digits: `XXXX XXXX 9346`.
String maskAadhar(String number) {
  final digits = _digitsOf(number);
  if (digits.length <= 4) return 'XXXX';
  return 'XXXX XXXX ${digits.substring(digits.length - 4)}';
}

/// Groups the number the way it is printed on the card: `1234 5678 9346`.
String groupAadhar(String number) => _digitsOf(number)
    .replaceAllMapped(RegExp(r'.{4}(?=.)'), (match) => '${match[0]} ');

String _digitsOf(String number) => number.replaceAll(RegExp(r'\D'), '');
