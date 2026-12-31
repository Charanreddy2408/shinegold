import 'dart:math';

import 'package:flutter/services.dart';

/// Hides all but the last 4 digits: `XXXX XXXX 9346`.
String maskAadhar(String number) {
  final digits = _digitsOf(number);
  if (digits.length <= 4) return 'XXXX';
  return 'XXXX XXXX ${digits.substring(digits.length - 4)}';
}

/// Groups the number the way it is printed on the card: `1234 5678 9346`.
String groupAadhar(String number) => _digitsOf(number)
    .replaceAllMapped(RegExp(r'.{4}(?=.)'), (match) => '${match[0]} ');

/// Groups the number while it is typed or pasted, and stops at 12 digits.
class AadharInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue now) {
    var digits = _digitsOf(now.text);
    if (digits.length > 12) digits = digits.substring(0, 12);
    final text = groupAadhar(digits);
    // The cursor stays after the same digit, whatever spaces came or went.
    final before = _digitsOf(now.selection.textBefore(now.text)).length;
    final cursor = groupAadhar(digits.substring(0, min(before, digits.length)));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor.length),
    );
  }
}

String _digitsOf(String number) => number.replaceAll(RegExp(r'\D'), '');
