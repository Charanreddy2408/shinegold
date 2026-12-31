import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../utils/l10n_ext.dart';
import 'key_hint.dart';

/// The one main navigation: a bar at the bottom of a phone, a rail at the side
/// of a wide screen.
///
/// [onSearch] opens "Search everything". It gets a button in every tab header on
/// a phone, a place on the rail on a wide screen, and Ctrl+K or Cmd+K.
class ShineShell extends StatefulWidget {
  const ShineShell({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    required this.tabs,
    this.onSearch,
    this.busy,
  });

  static const double railBreakpoint = 840;

  /// The search button's action for a page inside a tab, or null when the page
  /// is not in a tab or the rail already shows it.
  static VoidCallback? searchOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SearchScope>()?.onSearch;

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<ShineNavItem> items;

  /// Kept alive, so a tab opens exactly as it was left. May be shorter than
  /// [items] when the last item opens a sheet instead of a page.
  final List<Widget> tabs;

  /// Thin line across the top while something syncs.
  final Widget? busy;

  /// Left out where there is little enough to see at a glance.
  final Future<void> Function()? onSearch;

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
    if (!isCommand(event, LogicalKeyboardKey.keyK)) return false;
    // Only from a main tab, never over a visit or another sheet.
    if (ModalRoute.of(context)?.isCurrent ?? false) _search();
    return true;
  }

  Future<void> _search() async {
    final search = widget.onSearch;
    if (_searching || search == null) return;
    _searching = true;
    try {
      await search();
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
            onSearch: wide || widget.onSearch == null ? null : _search,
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
    final buttons = [
      for (var i = 0; i < items.length; i++)
        _NavButton(
          item: items[i],
          selected: i == currentIndex,
          onTap: () => onTap(i),
        ),
    ];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: !wide
          ? content
          : Row(
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.night, AppColors.nightMid],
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
                          for (final button in buttons)
                            SizedBox(height: 72, child: button),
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
                gradient: LinearGradient(
                  colors: [AppColors.night, AppColors.nightMid],
                ),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppSpacing.radiusXl),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: AppSpacing.navBarHeight,
                  child: Row(
                    children: [
                      for (final button in buttons) Expanded(child: button),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _SearchScope extends InheritedWidget {
  const _SearchScope({required this.onSearch, required super.child});

  final VoidCallback? onSearch;

  @override
  bool updateShouldNotify(_SearchScope old) =>
      (old.onSearch == null) != (onSearch == null);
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
                color: AppColors.sun,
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
    required this.selected,
    required this.onTap,
  });

  final ShineNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.sun : AppColors.onNightSoft;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
          splashColor: AppColors.sun.withValues(alpha: 0.16),
          highlightColor: AppColors.sun.withValues(alpha: 0.08),
          onTap: onTap,
          radius: 40,
          highlightShape: BoxShape.rectangle,
          containedInkWell: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: AppMotion.press,
                  width: 56,
                  height: 32,
                  decoration: ShapeDecoration(
                    gradient: selected
                        ? AppColors.sunGradient
                        : const LinearGradient(
                            colors: [Color(0x00FFC72C), Color(0x00F7AE00)],
                          ),
                    shape: AppTheme.shape(AppSpacing.radiusLg),
                  ),
                  child: Icon(
                    selected ? item.activeIcon : item.icon,
                    color: selected ? AppColors.ink : color,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 2),
                // Shrinks instead of cutting off: a tab must stay readable in
                // Telugu and Kannada and at large text sizes.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 12,
                          color: color,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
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
}

/// Keeps every tab alive and fades the new one through on a change.
class _TabStack extends StatefulWidget {
  const _TabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_TabStack> createState() => _TabStackState();
}

class _TabStackState extends State<_TabStack>
    with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: AppMotion.press,
    value: 1,
  );
  late final _opacity = _fade.drive(
    Tween(begin: 0.4, end: 1.0).chain(CurveTween(curve: AppMotion.easeOut)),
  );

  @override
  void didUpdateWidget(_TabStack old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _fade.forward(from: 0);
  }

  @override
  void dispose() {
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
          // A farm can be listed in two tabs; only the visible one may fly.
          for (var i = 0; i < widget.children.length; i++)
            HeroMode(enabled: i == widget.index, child: widget.children[i]),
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
