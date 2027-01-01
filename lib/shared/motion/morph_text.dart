import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_motion.dart';

/// Words that turn into other words: the letters both have slide over to their
/// new place, the rest goes and the new ones fade in.
///
/// "Sign in" becomes "Signing in…" without anybody reading it twice. Long
/// sentences, and Telugu and Kannada, whose letters join, move by whole words.
/// Reduced motion just changes them.
class MorphText extends StatefulWidget {
  const MorphText(this.text,
      {super.key, this.style, this.textAlign, this.maxLines});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;

  @override
  State<MorphText> createState() => _MorphTextState();
}

class _MorphTextState extends State<MorphText>
    with SingleTickerProviderStateMixin {
  late final _way = AnimationController(
    vsync: this,
    duration: AppMotion.dissolve,
    value: 1,
  );
  final _words = GlobalKey();
  _Morph? _morph;

  RenderParagraph? get _paragraph {
    RenderParagraph? found;
    void look(RenderObject object) {
      if (object is RenderParagraph) {
        found = object;
      } else {
        object.visitChildren(look);
      }
    }

    final top = _words.currentContext?.findRenderObject();
    if (top != null) look(top);
    return found;
  }

  @override
  void initState() {
    super.initState();
    _way.addStatusListener((status) {
      if (status.isCompleted && mounted) setState(_forget);
    });
  }

  @override
  void didUpdateWidget(MorphText old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text) return;
    _forget();
    final before = _paragraph;
    if (AppMotion.reduced(context) || before == null || !before.hasSize) {
      _way.value = 1;
      return;
    }
    _morph = _Morph(
      from: old.text,
      to: widget.text,
      before: _painterOf(before),
      room: before.size,
      after: () => _paragraph,
    );
    _way.forward(from: 0);
  }

  void _forget() {
    _morph?.dispose();
    _morph = null;
  }

  @override
  void dispose() {
    _way.dispose();
    _forget();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _MorphPainter(_way, _morph),
        child: Opacity(
          key: _words,
          // The real words hold the place and are read out all the while.
          opacity: _morph == null ? 1 : 0,
          alwaysIncludeSemantics: true,
          child: Text(
            widget.text,
            style: widget.style,
            textAlign: widget.textAlign,
            maxLines: widget.maxLines,
          ),
        ),
      );
}

/// The same words as in [paragraph], to be painted piece by piece.
TextPainter _painterOf(RenderParagraph paragraph) => TextPainter(
      text: paragraph.text,
      textAlign: paragraph.textAlign,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
      maxLines: paragraph.maxLines,
      locale: paragraph.locale,
      strutStyle: paragraph.strutStyle,
      textHeightBehavior: paragraph.textHeightBehavior,
    )..layout(maxWidth: paragraph.size.width + 0.5);

/// A piece of a text: a letter, or a word.
typedef _Piece = ({String text, int start});

class _Morph {
  _Morph({
    required String from,
    required String to,
    required this.before,
    required this.room,
    required this.after,
  }) {
    final whole =
        _joined.hasMatch(from + to) || math.max(from.length, to.length) > _long;
    _old = _pieces(from, whole);
    _new = _pieces(to, whole);
    _pairs = _shared(_old, _new);
  }

  static const _long = 32;
  static final _joined = RegExp('[\u0C00-\u0CFF]');

  final TextPainter before;
  final Size room;
  final RenderParagraph? Function() after;
  late final List<_Piece> _old, _new;

  /// Which old piece becomes which new one.
  late final Map<int, int> _pairs;
  TextPainter? _painter;

  final leaving = <Rect>[], coming = <Rect>[];
  final sliding = <(Rect from, Rect to)>[];

  /// Ready once the new words have been laid out.
  TextPainter? get now {
    if (_painter case final painter?) return painter;
    final paragraph = after();
    if (paragraph == null || !paragraph.hasSize) return null;
    final painter = _painterOf(paragraph);
    final kept = _pairs.map((old, now) => MapEntry(now, old));
    for (final (i, piece) in _old.indexed) {
      if (!_pairs.containsKey(i)) leaving.addAll(_boxes(before, piece));
    }
    for (final (i, piece) in _new.indexed) {
      final to = _boxes(painter, piece);
      final from = kept.containsKey(i) ? _boxes(before, _old[kept[i]!]) : null;
      if (from != null && from.length == 1 && to.length == 1) {
        sliding.add((from.single, to.single));
      } else {
        coming.addAll(to);
        if (from != null) leaving.addAll(from);
      }
    }
    return _painter = painter;
  }

  static List<Rect> _boxes(TextPainter painter, _Piece piece) => [
        for (final box in painter.getBoxesForSelection(
          TextSelection(
            baseOffset: piece.start,
            extentOffset: piece.start + piece.text.length,
          ),
        ))
          if (box.right - box.left > 0.1) box.toRect(),
      ];

  static List<_Piece> _pieces(String text, bool whole) {
    if (whole) {
      return [
        for (final word in RegExp(r'\S+').allMatches(text))
          (text: word[0]!, start: word.start),
      ];
    }
    var at = 0;
    return [
      for (final letter in text.characters)
        (text: letter, start: (at += letter.length) - letter.length),
    ];
  }

  /// The longest row of pieces both have in the same order. What is the same at
  /// the start stays together, so "Sign" never comes apart.
  static Map<int, int> _shared(List<_Piece> a, List<_Piece> b) {
    final pairs = <int, int>{};
    var head = 0;
    while (head < a.length && head < b.length && a[head].text == b[head].text) {
      pairs[head] = head++;
    }
    final best = List.generate(
      a.length + 1,
      (_) => List.filled(b.length + 1, 0),
    );
    for (var i = a.length - 1; i >= head; i--) {
      for (var j = b.length - 1; j >= head; j--) {
        best[i][j] = a[i].text == b[j].text
            ? best[i + 1][j + 1] + 1
            : math.max(best[i + 1][j], best[i][j + 1]);
      }
    }
    for (var i = head, j = head; i < a.length && j < b.length;) {
      if (a[i].text == b[j].text) {
        pairs[i++] = j++;
      } else if (best[i + 1][j] >= best[i][j + 1]) {
        i++;
      } else {
        j++;
      }
    }
    return pairs;
  }

  void dispose() {
    before.dispose();
    _painter?.dispose();
  }
}

class _MorphPainter extends CustomPainter {
  _MorphPainter(this.way, this.morph) : super(repaint: way);

  final Animation<double> way;
  final _Morph? morph;

  @override
  void paint(Canvas canvas, Size size) {
    final morph = this.morph;
    final now = morph?.now;
    if (morph == null || now == null) return;
    final t = way.value;
    // Both start where the text starts, or share a middle.
    final shift = Offset(
      switch (now.textAlign) {
        TextAlign.center => (size.width - morph.room.width) / 2,
        _ => 0,
      },
      0,
    );
    final slide = AppMotion.easeOut.transform(t);
    for (final (from, to) in morph.sliding) {
      _piece(
        canvas,
        now,
        to,
        (from.topLeft + shift - to.topLeft) * (1 - slide),
      );
    }
    // The old ones make room before the new ones are there.
    _faded(canvas, size, 1 - const Interval(0, 0.4).transform(t), () {
      for (final box in morph.leaving) {
        _piece(canvas, morph.before, box, shift);
      }
    });
    _faded(
      canvas,
      size,
      const Interval(0.25, 1, curve: Curves.easeOut).transform(t),
      () {
        for (final box in morph.coming) {
          _piece(canvas, now, box, Offset.zero);
        }
      },
    );
  }

  /// Cut out of the whole line, so letters that lean on each other keep their
  /// shape.
  void _piece(Canvas canvas, TextPainter line, Rect box, Offset by) {
    canvas
      ..save()
      ..translate(by.dx, by.dy)
      ..clipRect(
        Rect.fromLTRB(box.left, box.top - 8, box.right, box.bottom + 8),
      );
    line.paint(canvas, Offset.zero);
    canvas.restore();
  }

  void _faded(Canvas canvas, Size size, double shown, VoidCallback draw) {
    if (shown <= 0) return;
    canvas.saveLayer(
      (Offset.zero & size).inflate(size.width + 40),
      Paint()..color = Color.fromRGBO(0, 0, 0, shown),
    );
    draw();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MorphPainter old) => old.morph != morph;
}
