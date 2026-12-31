import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../utils/l10n_ext.dart';
import 'balanced_text.dart';
import 'shine_bottom_nav.dart';

/// The page canvas: an optional [header] that stays put, then the content.
///
/// A hairline appears under the header once content scrolls beneath it.
class AppBackground extends StatefulWidget {
  const AppBackground({
    super.key,
    required this.child,
    this.header,
    this.maxWidth = 760,
  });

  final Widget child;
  final Widget? header;

  /// Lines and cards stay readable on a laptop instead of stretching across.
  final double maxWidth;

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground> {
  bool _scrolled = false;

  bool _onScroll(ScrollMetrics metrics) {
    if (metrics.axis != Axis.vertical) return false;
    final scrolled = metrics.extentBefore > 0;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    return false;
  }

  Widget _column(Widget child) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.maxWidth),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.header != null) ...[
            _column(widget.header!),
            AnimatedContainer(
              duration: AppMotion.press,
              height: 1,
              color: _scrolled ? AppColors.hairline : AppColors.canvas,
            ),
          ],
          Expanded(
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: (n) => _onScroll(n.metrics),
              child: _column(widget.child),
            ),
          ),
        ],
      ),
    );
  }
}

/// Page title on the canvas, with room for a back button and actions.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.trailing,
    this.leading,
  }) : assert(
          title != null || titleWidget != null,
          'Provide either title or titleWidget',
        );

  final String? title;
  final Widget? titleWidget;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final search = ShineShell.searchOf(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        // An icon button carries its own padding, so its side sits closer in
        // and the icon still lines up with the content below.
        padding: EdgeInsets.fromLTRB(
          leading == null ? AppSpacing.lg : AppSpacing.xs,
          AppSpacing.md,
          trailing == null && search == null ? AppSpacing.lg : AppSpacing.sm,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            if (leading != null) leading!,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleWidget ??
                      Semantics(
                        header: true,
                        child: BalancedText(
                          title!,
                          maxLines: 2,
                          style: text.headlineMedium,
                        ),
                      ),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(subtitle!, style: text.bodyMedium),
                ],
              ),
            ),
            if (trailing != null)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width / 2,
                ),
                child: trailing!,
              ),
            if (search != null)
              IconButton(
                onPressed: search,
                tooltip: context.l10n.searchEverything,
                icon: const Icon(Icons.search_rounded),
              ),
          ],
        ),
      ),
    );
  }
}
