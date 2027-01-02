import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../utils/l10n_ext.dart';
import 'glide.dart';
import 'key_hint.dart';
import 'plus_menu.dart';

/// The one main navigation: a bar at the bottom of a phone, a rail at the side
/// of a wide screen.
///
/// With [plus] the bar floats over the page, and a gold plus in its middle
/// starts something new. Pages in the tabs end with a [BarSpace].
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

  /// What the plus can start, asked for each time it opens.
  final List<PlusAction> Function()? plus;

  /// Starts with the given words, which may be none. Left out where there is
  /// little enough to see at a glance.
  final Future<void> Function(String words)? onSearch;

  @override
  State<ShineShell> createState() => _ShineShellState();
}

class _ShineShellState extends State<ShineShell> {
  bool _searching = false;
  final _plus = GlobalKey();

  void _openPlus() {
    final wide = MediaQuery.sizeOf(context).width >= ShineShell.railBreakpoint;
    unawaited(
      showPlusMenu(
        context,
        plus: _plus,
        actions: widget.plus!(),
        beside: wide,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    // Only from a main tab, never over a visit or another sheet.
    final here = ModalRoute.of(context)?.isCurrent ?? false;
    if (isCommand(event, LogicalKeyboardKey.keyK)) {
      if (here) _search();
      return true;
    }
    if (!here || event is! KeyDownEvent || !isPlainKey()) return false;
    if (event.character == '/' && widget.onSearch != null) {
      _search();
      return true;
    }
    if (event.character == '+' && widget.plus != null) {
      _openPlus();
      return true;
    }
    final number = int.tryParse(event.character ?? '') ?? 0;
    if (number < 1 || number > widget.items.length) return false;
    widget.onTap(number - 1);
    return true;
  }

  Future<void> _search([String words = '']) async {
    final search = widget.onSearch;
    if (_searching || search == null) return;
    _searching = true;
    try {
      await search(words);
    } finally {
      _searching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ShineShell(:currentIndex, :onTap, :items, :tabs, :busy) = widget;
    final wide = MediaQuery.sizeOf(context).width >= ShineShell.railBreakpoint;
    final content = Stack(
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
    final hasPlus = widget.plus != null;
    Widget buttons(Axis axis) => Glide(
          count: items.length,
          index: currentIndex,
          radius: AppSpacing.radiusLg,
          // The plus is the one gold thing, where there is one.
          look: hasPlus ? PillLook.soft : PillLook.gold,
          builder: (context, keys) => Flex(
            direction: axis,
            children: [
              for (final (i, item) in items.indexed) ...[
                if (hasPlus &&
                    axis == Axis.horizontal &&
                    i == items.length ~/ 2)
                  const SizedBox(width: PlusButton.size + AppSpacing.sm),
                _sized(
                  axis,
                  _NavButton(
                    item: item,
                    hint: axis == Axis.vertical ? '${i + 1}' : null,
                    pillKey: keys[i],
                    selected: i == currentIndex,
                    onLeaf: hasPlus,
                    onTap: () => onTap(i),
                  ),
                ),
              ],
            ],
          ),
        );

    final page = Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: hasPlus && !wide,
      body: !wide
          ? content
          : Row(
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
                          if (hasPlus) ...[
                            PlusButton(key: _plus, onPressed: _openPlus),
                            const SizedBox(height: AppSpacing.lg),
                          ],
                          if (widget.onSearch != null) ...[
                            _RailSearch(onTap: _search),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          buttons(Axis.vertical),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(child: content),
              ],
            ),
      bottomNavigationBar: wide
          ? null
          : hasPlus
              ? _FloatingBar(
                  tabs: buttons(Axis.horizontal),
                  plus: PlusButton(key: _plus, onPressed: _openPlus),
                )
              : DecoratedBox(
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
                      child: buttons(Axis.horizontal),
                    ),
                  ),
                ),
    );
    return PopScope(
      canPop: currentIndex == 0,
      onPopInvokedWithResult: (left, _) {
        if (!left) widget.onBackHome();
      },
      child: page,
    );
  }

  static Widget _sized(Axis axis, Widget button) => axis == Axis.horizontal
      ? Expanded(child: button)
      : SizedBox(
          height: AppSpacing.navBarHeight,
          width: double.infinity,
          child: button);
}

/// A white capsule over the page, with the plus standing a little out of it.
/// What is beside and under the capsule still belongs to the page.
class _FloatingBar extends StatelessWidget {
  const _FloatingBar({required this.tabs, required this.plus});

  /// How far the plus stands out at the top.
  static const double _out = AppSpacing.lg;

  final Widget tabs;
  final Widget plus;

  @override
  Widget build(BuildContext context) {
    final edge = MediaQuery.viewPaddingOf(context).bottom;
    final small = MediaQuery.sizeOf(context).width < 360;
    final bar = Padding(
      padding: EdgeInsets.fromLTRB(
        small ? AppSpacing.sm : AppSpacing.lg,
        0,
        small ? AppSpacing.sm : AppSpacing.lg,
        // Clear of the phone's own bar, and never on the edge of the screen.
        edge > 0 ? edge + AppSpacing.xs : AppSpacing.lg,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SizedBox(
            width: double.infinity,
            height: AppSpacing.navBarHeight + _out,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Positioned.fill(
                  top: _out,
                  child: DecoratedBox(
                    decoration: const ShapeDecoration(
                      color: AppColors.surfaceCard,
                      shape: StadiumBorder(),
                      shadows: AppColors.floatShadow,
                    ),
                    child: ClipPath(
                      clipper: const ShapeBorderClipper(shape: StadiumBorder()),
                      child: Padding(
                        // The first and the last clear of the round ends.
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        child: tabs,
                      ),
                    ),
                  ),
                ),
                plus,
              ],
            ),
          ),
        ),
      ),
    );
    return Stack(
      children: [
        // The page fades out on its way under the bar, and can still be tapped
        // beside it.
        const Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.canvasClear,
                    AppColors.canvas,
                    AppColors.canvas,
                  ],
                  stops: [0, 0.75, 1],
                ),
              ),
            ),
          ),
        ),
        bar,
      ],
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
  late Timer _next = Timer(_settled, _buildOne);

  @override
  void initState() {
    super.initState();
    _next;
  }

  void _buildOne() {
    for (var i = 0; i < widget.children.length; i++) {
      if (_built.contains(i)) continue;
      setState(() => _built.add(i));
      _next = Timer(_apart, _buildOne);
      return;
    }
  }

  @override
  void didUpdateWidget(_TabStack old) {
    super.didUpdateWidget(old);
    _built.add(widget.index);
    if (old.index != widget.index) _fade.forward(from: 0);
  }

  @override
  void dispose() {
    _next.cancel();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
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
