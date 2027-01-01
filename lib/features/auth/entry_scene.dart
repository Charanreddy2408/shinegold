import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/motion/springy.dart';
import '../../shared/utils/cramped.dart';
import '../../shared/widgets/balanced_text.dart';
import '../../shared/widgets/field_glass.dart';
import '../../shared/widgets/meadow.dart';
import '../../shared/widgets/shine_logo.dart';
import '../../shared/widgets/sky_field.dart';
import 'role_picker.dart';
import 'welcome_word.dart';

/// The pages before the app itself: the field with the logo in the sun, and the
/// form on a sheet in front of it. On a wide screen they stand side by side.
///
/// The sheet is as high as the form, so nothing in it stands apart, and all the
/// rest of the page is field. With the keyboard open, or on a small phone, the
/// scene gives its room to the form.
class EntryScene extends StatefulWidget {
  const EntryScene({
    super.key,
    this.title,
    this.below,
    this.people,
    required this.child,
    this.bottom,
  });

  /// Without one the page greets.
  final String? title;

  /// Under the title, still on the sky. Put away while somebody types.
  final Widget? below;

  /// On the edge of the sheet, as high as it is told.
  final Widget Function(double height)? people;

  /// The form, as high as it needs to be. It scrolls by itself where the page
  /// has less than that.
  final Widget child;

  /// The one main button, always in reach.
  final Widget? bottom;

  @override
  State<EntryScene> createState() => _EntrySceneState();
}

class _EntrySceneState extends State<EntryScene>
    with SingleTickerProviderStateMixin {
  static const double _wide = 900;

  final _stage = MeadowStage();
  late final _rise =
      AnimationController(vsync: this, duration: AppMotion.arrive);
  bool _begun = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_begun) return;
    _begun = true;
    if (AppMotion.reduced(context)) {
      _rise.value = 1;
    } else {
      unawaited(_rise.forward().orCancel.catchError((_) {}));
    }
  }

  @override
  void dispose() {
    _rise.dispose();
    _stage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width >= _wide && media.size.height >= 560) {
      return _sideBySide(context);
    }
    final typing = media.viewInsets.bottom > 0;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, page) {
          final padding = MediaQuery.paddingOf(context);
          final beside = page.maxWidth >= _Top.roomBeside;
          final tabs = widget.below != null &&
              !typing &&
              (beside || page.maxHeight >= 480);
          final least = padding.top + (tabs && !beside ? 160 : 80);
          final room = page.maxHeight - least - padding.bottom;
          return CustomMultiChildLayout(
            delegate: _PageLayout(least),
            children: [
              LayoutId(
                id: _Layer.field,
                child: Meadow(stage: _stage, calm: typing),
              ),
              LayoutId(
                id: _Layer.top,
                child: OnSky(
                  child: _Top(
                    stage: _stage,
                    title: widget.title,
                    below: widget.below,
                    tabs: tabs,
                    // By the page and not by what is left of it at the moment,
                    // or a word about a mistake would turn it all round.
                    inLine: page.maxHeight - padding.vertical < 700 ||
                        isCramped(context),
                  ),
                ),
              ),
              LayoutId(
                id: _Layer.sheet,
                child: _Room(
                  room: switch (typing) {
                    false => SheetRoom.whole,
                    true when room < _form(context) => SheetRoom.short,
                    true => SheetRoom.typing,
                  },
                  child: _Sheet(
                    rise: _rise,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.people case final people?)
                          Springy(
                            to: _peopleHeight(context, room, typing),
                            builder: (_, height, __) => Padding(
                              padding: EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                math.min(height, AppSpacing.lg),
                                AppSpacing.lg,
                                0,
                              ),
                              child: people(height),
                            ),
                          ),
                        Flexible(child: widget.child),
                        if (widget.bottom case final bottom?)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.sm,
                              AppSpacing.lg,
                              AppSpacing.lg,
                            ),
                            child: bottom,
                          ),
                        SizedBox(height: padding.bottom),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// About what two fields, the button and the line under it need.
  static double _form(BuildContext context) =>
      296 + 120 * (MediaQuery.textScalerOf(context).scale(1) - 1);

  /// The tallest way for them to stand that leaves the form its room. While
  /// somebody types on a small phone they step aside.
  static double _peopleHeight(BuildContext context, double room, bool typing) {
    final left = room - _form(context) - AppSpacing.lg;
    final tall = RolePicker.tall(context);
    if (left >= tall) return tall;
    return typing && left < RolePicker.low ? 0 : RolePicker.low;
  }

  Widget _sideBySide(BuildContext context) => Scaffold(
        body: Row(
          children: [
            const Expanded(
              child: Meadow(
                sun: Alignment(0, -0.28),
                horizon: 0.72,
                child: Align(
                  alignment: Alignment(0, -0.4),
                  child: FlyingLogo(size: 300),
                ),
              ),
            ),
            SizedBox(
              width: 520,
              child: FieldGlass(
                radius: 0,
                child: SafeArea(
                  left: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxWidth: 440, maxHeight: 760),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          switch (widget.title) {
                            null => const WelcomeWord(),
                            final title => _Title(title, big: true),
                          },
                          if (widget.below case final below?) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Center(child: below),
                          ],
                          if (widget.people case final people?)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                // The faces look over the edge.
                                AppSpacing.xxxl + AppSpacing.sm,
                                AppSpacing.lg,
                                0,
                              ),
                              child: people(RolePicker.tall(context)),
                            ),
                          Flexible(child: widget.child),
                          if (widget.bottom case final bottom?)
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: bottom,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

/// What a form on the sheet has to know about the page around it.
enum SheetRoom {
  whole,

  /// The keyboard is open.
  typing,

  /// It leaves too little: only what is needed to type.
  short;

  static SheetRoom of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Room>()?.room ?? whole;
}

class _Room extends InheritedWidget {
  const _Room({required this.room, required super.child});

  final SheetRoom room;

  @override
  bool updateShouldNotify(_Room old) => old.room != room;
}

enum _Layer { field, top, sheet }

/// The sheet takes the height it needs, whatever is above it is sky and field.
class _PageLayout extends MultiChildLayoutDelegate {
  _PageLayout(this.least);

  /// What the part above the sheet keeps in any case.
  final double least;

  @override
  void performLayout(Size size) {
    final sheet = layoutChild(
      _Layer.sheet,
      BoxConstraints(
        minWidth: size.width,
        maxWidth: size.width,
        maxHeight: math.max(0, size.height - least),
      ),
    );
    final edge = size.height - sheet.height;
    positionChild(_Layer.sheet, Offset(0, edge));
    layoutChild(_Layer.top, BoxConstraints.tight(Size(size.width, edge)));
    layoutChild(_Layer.field, BoxConstraints.tight(size));
  }

  @override
  bool shouldRelayout(_PageLayout old) => old.least != least;
}

/// The logo in the sun, the greeting and the languages. Under each other where
/// there is room for it, else in one line. When the room changes, one turns
/// into the other.
class _Top extends StatelessWidget {
  const _Top({
    required this.stage,
    required this.title,
    required this.below,
    required this.tabs,
    required this.inLine,
  });

  final MeadowStage stage;
  final String? title;
  final Widget? below;

  /// Whether [below] is there at the moment.
  final bool tabs;

  /// The greeting beside the logo instead of under it.
  final bool inLine;

  /// From here on [below] fits in the same line, such as on a phone held
  /// sideways.
  static const double roomBeside = 560;

  static const double _logo = 136;

  @override
  Widget build(BuildContext context) => Springy(
        to: inLine ? 1 : 0,
        builder: (context, turned, _) => Springy(
          to: tabs ? 1 : 0,
          builder: (context, shown, _) => CustomMultiChildLayout(
            delegate: _TopLayout(
              edge: MediaQuery.paddingOf(context).top,
              turned: turned.clamp(0.0, 1.0),
              shown: shown.clamp(0.0, 1.0),
              letters: MediaQuery.textScalerOf(context).scale(1),
              stage: stage,
            ),
            children: [
              LayoutId(
                id: _Part.logo,
                child: const FittedBox(child: FlyingLogo(size: _logo)),
              ),
              if (title == null)
                LayoutId(id: _Part.greeting, child: const WelcomeWord())
              else ...[
                // A title may have two lines, so it changes over.
                if (turned < 1)
                  LayoutId(
                    id: _Part.under,
                    child: Opacity(
                      opacity: (1 - turned * 2).clamp(0.0, 1.0),
                      child: _Title(title!, big: true),
                    ),
                  ),
                if (turned > 0)
                  LayoutId(
                    id: _Part.beside,
                    child: Opacity(
                      opacity: (turned * 2 - 1).clamp(0.0, 1.0),
                      child: _Title(title!),
                    ),
                  ),
              ],
              if (below case final below?)
                LayoutId(
                  id: _Part.below,
                  child: ExcludeFocus(
                    excluding: !tabs,
                    child: IgnorePointer(
                      ignoring: !tabs,
                      child: Opacity(
                        opacity: shown.clamp(0.0, 1.0),
                        child: _Comes(child: below),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}

enum _Part { logo, greeting, under, beside, below }

class _TopLayout extends MultiChildLayoutDelegate {
  _TopLayout({
    required this.edge,
    required this.turned,
    required this.shown,
    required this.letters,
    required this.stage,
  });

  /// The status bar.
  final double edge;

  /// 0 under each other, 1 in one line.
  final double turned;

  /// How much of the languages is there.
  final double shown;

  /// How large the phone writes.
  final double letters;
  final MeadowStage stage;

  /// The land to be seen at the very least, when the logo can still shrink.
  static const _land = 72.0;
  static const _greeting = WelcomeWord.height;

  /// How much smaller the greeting is beside the logo.
  static const _beside = 0.57;
  static const _gap = AppSpacing.sm;

  @override
  void performLayout(Size size) {
    final Size(width: w, height: h) = size;
    final tabs = hasChild(_Part.below)
        ? layoutChild(_Part.below, BoxConstraints(maxWidth: w))
        : Size.zero;
    final row = tabs.height * shown;

    // Under each other. What is left over is land, and a little of it air.
    final spare = h - edge - _gap * 3 - row - _land;
    final part = (spare / (_Top._logo + _greeting)).clamp(0.6, 1.0);
    final air = ((spare - _Top._logo - _greeting) * 0.25).clamp(0.0, 24.0);
    final big = _Top._logo * part;
    final top = edge + _gap + air;
    var words = _greeting * part;
    if (hasChild(_Part.under)) {
      final under = layoutChild(
        _Part.under,
        BoxConstraints(maxWidth: w),
      );
      words = under.height;
      positionChild(
        _Part.under,
        Offset((w - under.width) / 2, top + big + _gap),
      );
    }

    // In one line, with the languages in it too where they fit.
    final sideways = w >= _Top.roomBeside;
    final small =
        (h - edge - _gap * 3 - (sideways ? 0 : row) - 24).clamp(40.0, 64.0);
    const side = AppSpacing.lg;
    final left = side * 2 + small;
    final wide = math.max(0.0, w - left - side - (sideways ? tabs.width : 0));
    if (hasChild(_Part.beside)) {
      final beside = layoutChild(_Part.beside, BoxConstraints(maxWidth: wide));
      positionChild(
        _Part.beside,
        Offset(left, edge + _gap + (small - beside.height) / 2),
      );
    }

    double at(double under, double beside) =>
        lerpDouble(under, beside, turned)!;
    // The greeting is one word on its way from the one place to the other.
    if (hasChild(_Part.greeting)) {
      final word = layoutChild(
        _Part.greeting,
        BoxConstraints(
          maxWidth: at(w - side * 2, wide),
          maxHeight: at(words, _greeting * _beside * letters),
        ),
      );
      positionChild(
        _Part.greeting,
        Offset(
          at((w - word.width) / 2, left),
          at(top + big + _gap, edge + _gap + (small - word.height) / 2),
        ),
      );
    }
    final logo = at(big, small);
    layoutChild(_Part.logo, BoxConstraints.tight(Size.square(logo)));
    final place = Offset(at((w - logo) / 2, side), at(top, edge + _gap));
    positionChild(_Part.logo, place);
    final end = at(top + big + _gap + words, edge + _gap + small);
    final middle = (w - tabs.width) / 2;
    if (hasChild(_Part.below)) {
      positionChild(
        _Part.below,
        sideways
            ? Offset(
                at(middle, w - tabs.width),
                at(end, edge + _gap + (small - tabs.height) / 2),
              )
            : Offset(middle, end),
      );
    }
    final lowest = end + (sideways ? at(row, 0) : row);
    stage.place(
      sun: place + Offset(logo / 2, logo / 2),
      // Always some land between the last words and the sheet.
      hills: math.min(lowest + _gap, h - 24),
      foot: h,
    );
  }

  @override
  bool shouldRelayout(_TopLayout old) =>
      old.edge != edge ||
      old.turned != turned ||
      old.shown != shown ||
      old.letters != letters;
}

/// The last thing to come in on the sky.
class _Comes extends StatelessWidget {
  const _Comes({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = AppMotion.reduced(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.arrive,
      curve: const Interval(0.5, 1, curve: AppMotion.easeOut),
      builder: (_, here, child) => Opacity(
        opacity: here,
        child: Transform.translate(
          offset: Offset(0, still ? 0 : 12 * (1 - here)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// The logo, flying from its place on one page to its place on the next.
class FlyingLogo extends StatelessWidget {
  const FlyingLogo({
    super.key,
    required this.size,
    this.grown = kAlwaysCompleteAnimation,
  });

  final double size;
  final Animation<double> grown;

  @override
  Widget build(BuildContext context) => Hero(
        tag: FlyingLogo,
        // When the page it flies to is replaced on the way, such as by a
        // sign-in that is already answered, nobody takes the copy away. So it
        // goes by itself.
        flightShuttleBuilder: (_, __, ___, ____, _____) =>
            TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: AppMotion.reveal + AppMotion.quick,
          builder: (_, done, child) =>
              done < 1 ? child! : const SizedBox.shrink(),
          child: FittedBox(child: ShineLogo(size: size)),
        ),
        child: ShineLogo(size: size, grown: grown),
      );
}

class _Title extends StatelessWidget {
  const _Title(this.title, {this.big = false});

  final String title;

  /// In the middle under the logo, not beside it.
  final bool big;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final words = BalancedText(
      title,
      maxLines: 2,
      textAlign: big ? TextAlign.center : TextAlign.start,
      style: big ? text.displaySmall : text.headlineSmall,
    );
    return Semantics(
      header: true,
      child: big
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: SizedBox(width: double.infinity, child: words),
            )
          : words,
    );
  }
}

/// The sheet in front of the hills, of glass the field shines through. It comes
/// up from the foot of the screen once, while the field moves into its place.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.rise, required this.child});

  final Animation<double> rise;
  final Widget child;

  @override
  Widget build(BuildContext context) => SlideTransition(
        position: rise.drive(
          Tween(begin: const Offset(0, 0.6), end: Offset.zero)
              .chain(CurveTween(curve: AppMotion.drawer)),
        ),
        child: FieldGlass(
          radius: AppSpacing.radiusXl,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: child,
            ),
          ),
        ),
      );
}
