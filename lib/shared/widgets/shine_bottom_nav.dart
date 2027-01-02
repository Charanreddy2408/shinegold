import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../motion/behind_opening.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../motion/springy.dart';
import '../utils/l10n_ext.dart';
import 'floating_bar.dart';
import 'glide.dart';
import 'key_hint.dart';
import 'plus_menu.dart';

/// The one main navigation: a bar at the bottom of a phone, a rail at the side
/// of a wide screen.
///
/// With [plus] the bar floats over the page as a white pill with a gold plus
/// beside it, and grows into a card with everything that is not a tab
/// ([FloatingBar]). Pages in the tabs end with a [BarSpace].
///
/// [onSearch] opens the universal search. It gets a button in every tab header on
/// a phone, a place on the rail on a wide screen, and Ctrl+K, Cmd+K or /. The
/// number keys open the tabs.
class ShineShell extends StatefulWidget {
  const ShineShell({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    required this.tabs,
    required this.onBackHome,
    this.onSearch,
    this.busy,
    this.plus,
  });

  static const double railBreakpoint = 840;

  /// The search button's action for a page inside a tab, or null when the page
  /// is not in a tab or the rail already shows it.
  static VoidCallback? searchOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SearchScope>();
    return scope == null || !scope.button ? null : () => scope.onSearch!('');
  }

  /// Searches the whole app for some words, from a page inside a tab.
  static ValueChanged<String>? searchFor(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SearchScope>()?.onSearch;

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// The back button in any tab but the first. From the first it leaves the
  /// app.
  final VoidCallback onBackHome;
  final List<ShineNavItem> items;

  /// Kept alive, so a tab opens exactly as it was left. May be shorter than
  /// [items] when the last item opens a sheet instead of a page.
  final List<Widget> tabs;

  /// Thin line across the top while something syncs.
  final Widget? busy;

  /// What is behind the plus, asked for each time it opens.
  final PlusMenu Function()? plus;

  /// Starts with the given words, which may be none. Left out where there is
  /// little enough to see at a glance.
  final Future<void> Function(String words)? onSearch;

  @override
  State<ShineShell> createState() => _ShineShellState();
}

class _ShineShellState extends State<ShineShell>
    with SingleTickerProviderStateMixin {
  bool _searching = false;

  /// How far the card of the plus is open, from 0 to 1.
  late final AnimationController _card;

  /// Where the card is going.
  bool _open = false;

  /// What is in the card, as long as any of it can be seen.
  PlusMenu? _menu;

  bool get _still => AppMotion.reduced(context);

  void _unfold(bool open, {double? speed}) {
    if (open && !_open) {
      unawaited(HapticFeedback.selectionClick());
      // The keyboard would lie over the card, and a message under it.
      FocusManager.instance.primaryFocus?.unfocus();
      ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    }
    if (open) _menu ??= widget.plus!();
    setState(() => _open = open);
    final end = open ? 1.0 : 0.0;
    final going = _still
        ? _card.animateTo(end, duration: AppMotion.exit)
        : _card.animateWith(
            springTo(
              open ? AppSprings.unfold : AppSprings.layout,
              _card,
              end,
              velocity: speed,
            ),
          );
    going.whenCompleteOrCancel(() {
      if (mounted && !_open && _card.value == 0 && _menu != null) {
        setState(() => _menu = null);
      }
    });
  }

  void _pull(double by) {
    if (_menu == null) {
      if (by <= 0) return;
      setState(() => _menu = widget.plus!());
    }
    _card.value += by;
  }

  void _letGo(double speed) {
    if (_menu == null) return;
    // A flick is enough. Otherwise it goes to where it is nearer.
    _unfold(speed.abs() > 0.8 ? speed > 0 : _card.value > 0.5, speed: speed);
  }

  /// The card closes while what was chosen opens.
  void _choose(VoidCallback run) {
    _unfold(false);
    run();
  }

  void _onTab(int index) {
    if (_open) _unfold(false);
    widget.onTap(index);
  }

  @override
  void initState() {
    super.initState();
    _card = AnimationController(vsync: this);
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _card.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    // Only from a main tab, never over a visit or another sheet.
    final here = ModalRoute.of(context)?.isCurrent ?? false;
    if (isCommand(event, LogicalKeyboardKey.keyK)) {
      if (here) _search();
      return true;
    }
    if (!here || event is! KeyDownEvent) return false;
    if (_open && event.logicalKey == LogicalKeyboardKey.escape) {
      _unfold(false);
      return true;
    }
    if (!isPlainKey()) return false;
    if (event.character == '/' && widget.onSearch != null) {
      _search();
      return true;
    }
    if (event.character == '+' && widget.plus != null) {
      _unfold(!_open);
      return true;
    }
    final number = int.tryParse(event.character ?? '') ?? 0;
    if (number < 1 || number > widget.items.length) return false;
    _onTab(number - 1);
    return true;
  }

  Future<void> _search([String words = '']) async {
    final search = widget.onSearch;
    if (_searching || search == null) return;
    if (_open) _unfold(false);
    _searching = true;
    try {
      await search(words);
    } finally {
      _searching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ShineShell(:currentIndex, :items, :tabs, :busy) = widget;
    final wide = MediaQuery.sizeOf(context).width >= ShineShell.railBreakpoint;
    final hasPlus = widget.plus != null;
    final Widget content = Stack(
      children: [
        Positioned.fill(
          child: _SearchScope(
            onSearch: widget.onSearch == null ? null : _search,
            button: !wide && widget.onSearch != null,
            child: _TabStack(index: currentIndex, children: tabs),
          ),
        ),
        if (busy != null)
          Positioned(
            top: MediaQuery.paddingOf(context).top,
            left: 0,
            right: 0,
            child: busy,
          ),
      ],
    );

    final page = wide
        ? _wide(content)
        : hasPlus
            ? _floating(content)
            : _standing(content);
    return PopScope(
      canPop: currentIndex == 0 && !_open,
      onPopInvokedWithResult: (left, _) {
        if (left) return;
        _open ? _unfold(false) : widget.onBackHome();
      },
      child: page,
    );
  }

  /// The tabs with their names, in a rail or in the bar of a phone.
  Widget _named(Axis axis) => Glide(
        count: widget.items.length,
        index: widget.currentIndex,
        radius: AppSpacing.radiusLg,
        // The plus is the one gold thing, where there is one.
        look: widget.plus == null ? PillLook.gold : PillLook.soft,
        builder: (context, keys) => Flex(
          direction: axis,
          children: [
            for (final (i, item) in widget.items.indexed)
              _sized(
                axis,
                _NavButton(
                  item: item,
                  hint: axis == Axis.vertical ? '${i + 1}' : null,
                  pillKey: keys[i],
                  selected: i == widget.currentIndex,
                  onLeaf: widget.plus != null,
                  onTap: () => _onTab(i),
                ),
              ),
          ],
        ),
      );

  /// While the card is open nothing on the page moves, listens or is read out.
  /// Standing still it also costs nothing to keep out of focus.
  Widget _behind(Widget content) => TickerMode(
        enabled: !_open,
        child: ExcludeFocus(
          excluding: _open,
          child: RepaintBoundary(child: content),
        ),
      );

  Widget _asMenu(Widget card) => BlockSemantics(
        blocking: _open,
        child: Semantics(
          scopesRoute: _open,
          namesRoute: _open,
          explicitChildNodes: true,
          label: _open ? context.l10n.menu : null,
          onDismiss: _open ? () => _unfold(false) : null,
          child: RepaintBoundary(child: card),
        ),
      );

  PlusButton _plusButton() => PlusButton(
        open: _open,
        turn: _still ? AlwaysStoppedAnimation(_open ? 1 : 0) : _card,
        onPressed: () => _unfold(!_open),
      );

  Widget _floating(Widget content) {
    final Animation<double> open =
        _still ? AlwaysStoppedAnimation(_open ? 1.0 : 0.0) : _card;
    return Stack(
      children: [
        _behind(
          Scaffold(
            backgroundColor: AppColors.canvas,
            extendBody: true,
            body: content,
            // Only holds the place, for the end of the pages and for messages.
            bottomNavigationBar: IgnorePointer(
              child: SizedBox(
                height: FloatingBar.foot(context) + FloatingBar.height + _clear,
              ),
            ),
          ),
        ),
        const Positioned(left: 0, right: 0, bottom: 0, child: BarMist()),
        if (_menu != null)
          Positioned.fill(
            key: const ValueKey('scrim'),
            child: PlusScrim(open: _card, onTap: () => _unfold(false)),
          ),
        Positioned.fill(
          key: const ValueKey('bar'),
          child: _asMenu(
            FloatingBar(
              open: open,
              onPull: _pull,
              onLetGo: _letGo,
              menu: switch (_menu) {
                null => null,
                final menu => PlusMenuList(
                    menu: menu,
                    shown: _card,
                    onChosen: _choose,
                  ),
              },
              tabs: Glide(
                count: widget.items.length,
                index: widget.currentIndex,
                look: PillLook.soft,
                builder: (context, keys) => Row(
                  children: [
                    for (final (i, item) in widget.items.indexed)
                      Expanded(
                        child: _PillTab(
                          key: keys[i],
                          item: item,
                          selected: i == widget.currentIndex,
                          open: open,
                          onTap: () => _onTab(i),
                        ),
                      ),
                  ],
                ),
              ),
              plus: _plusButton(),
            ),
          ),
        ),
      ],
    );
  }

  /// Between the end of a page and the floating bar.
  static const double _clear = AppSpacing.lg;

  Widget _standing(Widget content) => Scaffold(
        backgroundColor: AppColors.canvas,
        body: content,
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radiusXl),
            ),
            boxShadow: AppColors.barShadow,
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: AppSpacing.navBarHeight,
              child: _named(Axis.horizontal),
            ),
          ),
        ),
      );

  Widget _wide(Widget content) => Scaffold(
        backgroundColor: AppColors.canvas,
        body: Row(
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surfaceCard,
                border: BorderDirectional(
                  end: BorderSide(color: AppColors.hairline),
                ),
              ),
              child: SafeArea(
                right: false,
                child: SizedBox(
                  width: 104,
                  child: Column(
                    children: [
                      const SizedBox(height: AppSpacing.lg),
                      if (widget.plus != null) ...[
                        _plusButton(),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (widget.onSearch != null) ...[
                        _RailSearch(onTap: _search),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      _named(Axis.vertical),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: widget.plus == null
                  ? content
                  : Stack(
                      children: [
                        _behind(content),
                        if (_menu case final menu?) ...[
                          Positioned.fill(
                            child: PlusScrim(
                              open: _card,
                              onTap: () => _unfold(false),
                            ),
                          ),
                          Positioned.fill(
                            child: _asMenu(
                              _SideCard(
                                open: _card,
                                child: PlusMenuList(
                                  menu: menu,
                                  shown: _card,
                                  fromBottom: false,
                                  onChosen: _choose,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      );

  static Widget _sized(Axis axis, Widget button) => axis == Axis.horizontal
      ? Expanded(child: button)
      : SizedBox(
          height: AppSpacing.navBarHeight,
          width: double.infinity,
          child: button);
}

/// The card of the plus on a wide screen. It comes out of the plus in the rail.
class _SideCard extends StatelessWidget {
  const _SideCard({required this.open, required this.child});

  final Animation<double> open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      constraints: const BoxConstraints(maxWidth: 376),
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.all(Radius.circular(AppSpacing.radiusXl)),
        boxShadow: AppColors.floatShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
        child: child,
      ),
    );
    return SafeArea(
      left: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Align(
          alignment: Alignment.topLeft,
          child: FadeTransition(
            opacity: open,
            child: AppMotion.reduced(context)
                ? card
                : ScaleTransition(
                    scale: open.drive(Tween(begin: 0.96, end: 1)),
                    alignment: Alignment.topLeft,
                    child: card,
                  ),
          ),
        ),
      ),
    );
  }
}

/// The end of a page that scrolls under the floating navigation, so its last
/// line can be read and tapped. On other pages it only clears the phone's edge.
class BarSpace extends StatelessWidget {
  const BarSpace({super.key});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: MediaQuery.paddingOf(context).bottom);
}

class _SearchScope extends InheritedWidget {
  const _SearchScope({
    required this.onSearch,
    required this.button,
    required super.child,
  });

  final ValueChanged<String>? onSearch;

  /// Whether the pages show the button. Beside a rail they do not: it is there.
  final bool button;

  @override
  bool updateShouldNotify(_SearchScope old) =>
      (old.onSearch == null) != (onSearch == null) || old.button != button;
}

class _RailSearch extends StatelessWidget {
  const _RailSearch({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        customBorder: AppTheme.shape(AppSpacing.radiusMd),
        onTap: onTap,
        child: SizedBox(
          width: 88,
          height: 72,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search_rounded,
                color: AppColors.leaf,
                semanticLabel: context.l10n.searchEverything,
              ),
              const SizedBox(height: AppSpacing.xs),
              KeyHint([commandKeyName, 'K']),
            ],
          ),
        ),
      ),
    );
  }
}

/// A tab in the floating pill: an icon, and its name while the card is open.
class _PillTab extends StatelessWidget {
  const _PillTab({
    super.key,
    required this.item,
    required this.selected,
    required this.open,
    required this.onTap,
  });

  /// Room for the name, also for the taller letters of Telugu and Kannada.
  static const double _name = 20;

  final ShineNavItem item;
  final bool selected;
  final Animation<double> open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.leaf : AppColors.textSecondary;
    return Tooltip(
      message: item.label,
      preferBelow: false,
      excludeFromSemantics: true,
      child: Semantics(
        selected: selected,
        button: true,
        label: item.label,
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          customBorder: const StadiumBorder(),
          splashColor: AppColors.lime.withValues(alpha: 0.16),
          highlightColor: AppColors.lime.withValues(alpha: 0.08),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: open,
                // In the middle of the pill until the name needs the room.
                builder: (_, child) => Transform.translate(
                  offset: Offset(
                    0,
                    _name / 2 * (1 - Curves.easeInOut.transform(open.value)),
                  ),
                  child: child,
                ),
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  color: color,
                  size: 24,
                ),
              ),
              SizedBox(
                height: _name,
                child: FadeTransition(
                  opacity: open.drive(
                    CurveTween(curve: const Interval(0.5, 1)),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: color,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.hint,
    required this.pillKey,
    required this.selected,
    required this.onLeaf,
    required this.onTap,
  });

  final ShineNavItem item;

  /// The key that opens it, shown when there is a keyboard.
  final String? hint;
  final GlobalKey pillKey;
  final bool selected;

  /// On the soft green pill instead of the gold one.
  final bool onLeaf;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = !selected
        ? AppColors.textMuted
        : onLeaf
            ? AppColors.leaf
            : AppColors.ink;
    final touch = onLeaf ? AppColors.lime : AppColors.sun;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          splashColor: touch.withValues(alpha: 0.16),
          highlightColor: touch.withValues(alpha: 0.08),
          onTap: onTap,
          child: _hinted(
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Only holds the place: the pill slides in behind it.
                SizedBox(
                  key: pillKey,
                  width: 56,
                  height: 32,
                  child: Icon(
                    selected ? item.activeIcon : item.icon,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                // Shrinks instead of cutting off: a tab must stay readable in
                // Telugu and Kannada and at large text sizes.
                Padding(
                  // Never against its neighbour or the edge of the screen.
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.label,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: color,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hinted(Widget child) => Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: child,
          ),
          if (hint != null)
            PositionedDirectional(top: 4, end: 4, child: KeyHint([hint!])),
        ],
      );
}

/// Keeps every tab alive and fades the new one through on a change.
///
/// Only the tab in sight is built at first. The others follow one by one once
/// it has settled, so the app opens fast and a tab is ready when it is tapped.
/// Nothing moves in a tab nobody sees.
class _TabStack extends StatefulWidget {
  const _TabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_TabStack> createState() => _TabStackState();
}

class _TabStackState extends State<_TabStack>
    with SingleTickerProviderStateMixin {
  static const _settled = Duration(milliseconds: 900);
  static const _apart = Duration(milliseconds: 250);

  late final _fade = AnimationController(
    vsync: this,
    duration: AppMotion.press,
    value: 1,
  );
  late final _opacity = _fade.drive(
    Tween(begin: 0.4, end: 1.0).chain(CurveTween(curve: AppMotion.easeOut)),
  );
  late final _built = {widget.index};
  Timer? _next;

  /// The other tabs are made while nothing moves and nobody touches the page:
  /// a tab takes more than a frame, which would be felt under a finger.
  void _wait([Duration pause = _settled]) {
    _next?.cancel();
    _next = null;
    if (_built.length < widget.children.length &&
        !BehindOpening.isCovered(context)) {
      _next = Timer(pause, _buildOne);
    }
  }

  void _buildOne() {
    for (var i = 0; i < widget.children.length; i++) {
      if (_built.contains(i)) continue;
      setState(() => _built.add(i));
      return _wait(_apart);
    }
  }

  bool _onScroll(ScrollNotification _) {
    if (_next != null) _wait();
    return false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _wait();
  }

  @override
  void didUpdateWidget(_TabStack old) {
    super.didUpdateWidget(old);
    _built.add(widget.index);
    if (old.index != widget.index) _fade.forward(from: 0);
  }

  @override
  void dispose() {
    _next?.cancel();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _next?.cancel(),
      onPointerUp: (_) => _wait(),
      onPointerCancel: (_) => _wait(),
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: FadeTransition(
          opacity: _opacity,
          child: IndexedStack(
            index: widget.index,
            children: [
              for (final (i, tab) in widget.children.indexed)
                if (_built.contains(i))
                  TickerMode(
                    enabled: i == widget.index,
                    // A farm can be listed in two tabs; only the visible one flies.
                    child: HeroMode(enabled: i == widget.index, child: tab),
                  )
                else
                  const SizedBox.shrink(),
            ],
          ),
        ),
      ),
    );
  }
}

class ShineNavItem {
  const ShineNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}
