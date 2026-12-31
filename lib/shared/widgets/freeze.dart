import 'package:flutter/widgets.dart';

/// Keeps a finished drawing as a picture, so things can move in front of it
/// without it being drawn again sixty times a second.
///
/// While [until] runs the drawing is live.
class Freeze extends StatefulWidget {
  const Freeze({super.key, required this.until, required this.child});

  final Animation<double> until;
  final Widget child;

  @override
  State<Freeze> createState() => _FreezeState();
}

class _FreezeState extends State<Freeze> {
  late final _still =
      SnapshotController(allowSnapshotting: widget.until.isCompleted);

  @override
  void initState() {
    super.initState();
    widget.until.addStatusListener(_check);
  }

  @override
  void didUpdateWidget(Freeze old) {
    super.didUpdateWidget(old);
    if (old.until == widget.until) return;
    old.until.removeStatusListener(_check);
    widget.until.addStatusListener(_check);
    _check(widget.until.status);
  }

  void _check(AnimationStatus status) =>
      _still.allowSnapshotting = status.isCompleted;

  @override
  void dispose() {
    widget.until.removeStatusListener(_check);
    _still.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SnapshotWidget(
        controller: _still,
        mode: SnapshotMode.permissive,
        autoresize: true,
        child: widget.child,
      );
}
