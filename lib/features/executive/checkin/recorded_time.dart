/// How long a recording really is. Time in which the phone held it back, such
/// as during a call, does not count.
class RecordedTime {
  Duration _before = Duration.zero;
  DateTime? _since;

  bool get running => _since != null;

  void start(DateTime now) {
    _before = Duration.zero;
    _since = now;
  }

  void hold(DateTime now) {
    _before = at(now);
    _since = null;
  }

  void goOn(DateTime now) => _since ??= now;

  Duration at(DateTime now) {
    final since = _since;
    return since == null ? _before : _before + now.difference(since);
  }
}
