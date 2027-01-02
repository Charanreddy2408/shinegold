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

/// The one main navigation: a bar at the bottom of a phone, a rail at the side
/// of a wide screen.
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

  /// Starts with the given words, which may be none. Left out where there is
  /// little enough to see at a glance.
  final Future<void> Function(String words)? onSearch;

  @override
  State<ShineShell> createState() => _ShineShellState();
}

class _ShineShellState extends State<ShineShell> {
  bool _searching = false;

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
    Widget buttons(Axis axis) => Glide(
          count: items.length,
          index: currentIndex,
          radius: AppSpacing.radiusLg,
          builder: (context, keys) => Flex(
            direction: axis,
            children: [
              for (final (i, item) in items.indexed)
                _sized(
                  axis,
                  _NavButton(
                    item: item,
                    hint: axis == Axis.vertical ? '${i + 1}' : null,
                    pillKey: keys[i],
                    selected: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        );

    final page = Scaffold(
      backgroundColor: AppColors.canvas,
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
    required this.onTap,
  });

  final ShineNavItem item;

  /// The key that opens it, shown when there is a keyboard.
  final String? hint;
  final GlobalKey pillKey;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.ink : AppColors.textMuted;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          splashColor: AppColors.sun.withValues(alpha: 0.16),
          highlightColor: AppColors.sun.withValues(alpha: 0.08),
          onTap: onTap,
          child: _hinted(
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Only holds the place: the gold pill slides in behind it.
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
