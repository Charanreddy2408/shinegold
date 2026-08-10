import 'package:flutter/widgets.dart';

import '../../data/models/enums.dart';
import 'l10n_ext.dart';

/// Order the buckets are offered in — nearest first, which is the order an
/// executive thinks in when a farmer names a date.
const interactionTimelineOptions = <InteractionTimeline>[
  InteractionTimeline.oneWeek,
  InteractionTimeline.twoWeeks,
  InteractionTimeline.threeWeeks,
  InteractionTimeline.fourWeeks,
  InteractionTimeline.twoMonths,
  InteractionTimeline.fourPlusMonths,
];

String interactionTimelineLabel(
  BuildContext context,
  InteractionTimeline timeline,
) {
  switch (timeline) {
    case InteractionTimeline.oneWeek:
      return context.l10n.timelineOneWeek;
    case InteractionTimeline.twoWeeks:
      return context.l10n.timelineTwoWeeks;
    case InteractionTimeline.threeWeeks:
      return context.l10n.timelineThreeWeeks;
    case InteractionTimeline.fourWeeks:
      return context.l10n.timelineFourWeeks;
    case InteractionTimeline.twoMonths:
      return context.l10n.timelineTwoMonths;
    case InteractionTimeline.fourPlusMonths:
      return context.l10n.timelineFourPlusMonths;
  }
}
