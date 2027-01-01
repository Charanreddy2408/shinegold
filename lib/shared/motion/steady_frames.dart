import 'package:flutter/widgets.dart';

/// The app's binding, with a clock of its own for everything that moves.
///
/// The first frame of a new page can take half as long as the page's entrance.
/// By the clock on the wall that half is then over before anybody saw it, and
/// the page jumps into its place. Here a late frame moves everything on by
/// [SteadyTime.most] and no more, so a movement takes a little longer and all
/// of it is seen.
class SteadyFrames extends WidgetsFlutterBinding {
  final _time = SteadyTime();

  @override
  void handleBeginFrame(Duration? rawTimeStamp) => super.handleBeginFrame(
        rawTimeStamp == null ? null : _time.at(rawTimeStamp),
      );
}

/// Takes the stumbles out of a row of times.
class SteadyTime {
  /// A phone that draws only twenty times a second is slow, not stumbling.
  static const most = Duration(milliseconds: 50);

  Duration? _last;
  Duration _lost = Duration.zero;

  Duration at(Duration now) {
    final late = now - (_last ?? now) - most;
    _last = now;
    if (late > Duration.zero) _lost += late;
    return now - _lost;
  }
}
