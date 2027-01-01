import 'package:flutter/services.dart';

/// A weight as people type it: `26.5`, `26,5`.
double? weightFrom(String typed) {
  final kg = double.tryParse(typed.trim().replaceAll(',', '.'));
  return kg == null || !kg.isFinite || kg < 0 ? null : kg;
}

/// The number pad with a point, for weights and amounts.
const numberPad = TextInputType.numberWithOptions(decimal: true);
final weightLetters =
    FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}([.,]\d{0,2})?'));
final amountLetters =
    FilteringTextInputFormatter.allow(RegExp(r'^\d{0,8}(\.\d{0,2})?'));
