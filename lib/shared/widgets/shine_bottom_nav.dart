import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';

/// The one main navigation: a bar at the bottom of a phone, a rail at the side
/// of a wide screen.
class ShineShell extends StatelessWidget {
  const ShineShell({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    required this.tabs,
    this.busy,
  });

  static const double railBreakpoint = 840;

  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<ShineNavItem> items;

  /// Kept alive, so a tab opens exactly as it was left. May be shorter than
  /// [items] when the last item opens a sheet instead of a page.
  final List<Widget> tabs;

  /// Thin line across the top while something syncs.
  final Widget? busy;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= railBreakpoint;
    final content = Stack(
      children: [
        Positioned.fill(child: _TabStack(index: currentIndex, children: tabs)),
        if (busy != null)
          Positioned(
            top: MediaQuery.paddingOf(context).top,
            left: 0,
            right: 0,
            child: busy!,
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
                    color: AppColors.surfaceCard,
                    border: Border(right: BorderSide(color: AppColors.hairline)),
                  ),
                  child: SafeArea(
                    right: false,
                    child: SizedBox(
                      width: 104,
                      child: Column(
                        children: [
                          const SizedBox(height: AppSpacing.lg),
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
                color: AppColors.surfaceCard,
                border: Border(top: BorderSide(color: AppColors.hairline)),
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
    final color = selected ? AppColors.leaf : AppColors.textMuted;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkResponse(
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
                    color: selected
                        ? AppColors.leafSoft
                        : AppColors.leafSoft.withValues(alpha: 0),
                    shape: AppTheme.shape(AppSpacing.radiusLg),
                  ),
                  child: Icon(
                    selected ? item.activeIcon : item.icon,
                    color: color,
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
