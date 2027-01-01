import 'package:flutter/widgets.dart';

import '../../core/theme/app_spacing.dart';

/// The corner that things in a card stand in. Whatever has corners itself asks
/// here, so a button, a photo or a mark fits every card it is put in.
class Corners extends InheritedWidget {
  const Corners({
    super.key,
    required this.outer,
    required this.gap,
    required super.child,
  });

  /// The radius of the card.
  final double outer;

  /// From its outside edge to what stands in it: the padding, and the border
  /// where that takes up room.
  final double gap;

  /// The radius here for something that has [own] when it stands alone.
  static double of(BuildContext context, double own) {
    final card = context.dependOnInheritedWidgetOfExactType<Corners>();
    return card == null
        ? own
        : AppSpacing.inner(card.outer, card.gap, own: own);
  }

  @override
  bool updateShouldNotify(Corners old) => old.outer != outer || old.gap != gap;
}
