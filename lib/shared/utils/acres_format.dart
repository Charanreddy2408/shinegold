import 'package:intl/intl.dart';

final _acres = NumberFormat('#,##,##0.##', 'en_IN');

/// Acreage to two decimals at most: `12`, `12.5`, `3.96`.
///
/// Boundary polygons produce values like 3.9584887807792346, and several
/// screens either printed that raw or rounded to one decimal — so the same
/// farm read differently depending on where you looked at it.
String formatAcres(double acres) => _acres.format(acres);
