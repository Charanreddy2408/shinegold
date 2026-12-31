import 'package:intl/intl.dart';

final _whole = NumberFormat('#,##,##0', 'en_IN');
final _paise = NumberFormat('#,##,##0.00', 'en_IN');
final _short = NumberFormat.compact(locale: 'en_IN');
final _kg = NumberFormat('#,##,##0.##', 'en_IN');

/// Paise as people write them: `₹12,450`, and `₹12,450.50` when it is not whole.
String rupees(int paise) =>
    '₹${paise % 100 == 0 ? _whole.format(paise ~/ 100) : _paise.format(paise / 100)}';

/// Short enough for a graph: `₹900`, `₹12.5T`, `₹1.2L`.
String rupeesShort(int paise) => '₹${_short.format(paise / 100)}';

/// A weight without needless zeros: `48`, `52.5`.
String kilos(double kg) => _kg.format(kg);

/// What someone typed, in paise. Null when it is not an amount.
int? paiseFrom(String typed) {
  final amount = double.tryParse(typed.replaceAll(RegExp('[₹, ]'), ''));
  return amount == null || !amount.isFinite ? null : (amount * 100).round();
}
