import 'package:intl/intl.dart';

final _km = NumberFormat('#,##,##0.#', 'en_IN');

/// Kilometres to one decimal at most: `22`, `5.1`, `227.9`.
String formatKm(double km) => _km.format(km);
