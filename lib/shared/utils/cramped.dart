import 'package:flutter/widgets.dart';

/// Large text or a very narrow phone: put things under each other instead of
/// side by side.
bool isCramped(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1.15 ||
    MediaQuery.sizeOf(context).width < 340;
