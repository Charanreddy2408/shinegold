import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../motion/behind_opening.dart';
import '../motion/skeleton_reveal.dart';
import '../utils/l10n_ext.dart';
import 'balanced_text.dart';
import 'sky_field.dart';
import 'quiet_refresh.dart';
import 'shine_bottom_nav.dart';

/// Every page: a [header] on the sky, and under it, in front of the hills, the
/// content on a light sheet with round corners.
///
/// With a [hero] the page opens on the sky itself, and the sheet slides up as
/// the person scrolls.
class AppBackground extends StatelessWidget {
  const AppBackground({
    super.key,
    required this.child,
    this.header,
    this.maxWidth = 760,
  })  : hero = null,
        hillsBehind = 0,
        hillsBelow = 0,
        sheet = const [],
        sheetSlivers = const [],
        controller = null,
        showsWork = false,
        inTurn = null,
        onRefresh = null;

  const AppBackground.hero({
    super.key,
    required Widget this.header,
    required Widget this.hero,
    required this.sheet,
    required Future<void> Function() this.onRefresh,
    this.hillsBehind = 0,
    this.hillsBelow = 40,
    this.sheetSlivers = const [],
    this.controller,
    this.showsWork = false,
    this.inTurn,
    this.maxWidth = 760,
  }) : child = const SizedBox.shrink();

  final Widget child;
  final Widget? header;
  final Widget? hero;

  /// How far the hills rise behind a [hero] of glass.
  final double hillsBehind;

  /// How much of the field shows between the [hero] and the sheet.
  final double hillsBelow;
  final List<Widget> sheet;

  /// More of the sheet, for lists too long to build at once.
  final List<Widget> sheetSlivers;
  final ScrollController? controller;
  final Future<void> Function()? onRefresh;

  /// For a [sheet] too much for one frame: its parts come [InTurn], those on
  /// the first screen at once. They do so again when this changes, such as when
  /// the page takes the place of its grey shapes.
  final Object? inTurn;

  /// See [QuietRefresh.showsWork].
  final bool showsWork;

  /// Lines and cards stay readable on a laptop instead of stretching across.
  final double maxWidth;

  static const _corners = BorderRadius.vertical(
    top: Radius.circular(AppSpacing.radiusXl),
  );

  Widget _column(Widget child) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      );

  Widget _header() => SizedBox(width: double.infinity, child: _column(header!));

  @override
  Widget build(BuildContext context) {
    if (header == null) {
      return ColoredBox(color: AppColors.canvas, child: _column(child));
    }
    return SkyField(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hero == null)
            OverHills(height: 16, child: OnSky(child: _header()))
          else
            OnSky(child: _header()),
          Expanded(
            child: hero == null
                ? ClipRRect(
                    borderRadius: _corners,
                    child: ColoredBox(
                      color: AppColors.canvas,
                      child: Stack(
                        children: [
                          // Clear of the round corners.
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: SkeletonReveal(
                              ground: AppColors.canvas,
                              child: _column(child),
                            ),
                          ),
                          const Positioned(
                            top: AppSpacing.sm,
                            left: 0,
                            right: 0,
                            height: AppSpacing.sm,
                            child: IgnorePointer(child: _TopFade()),
                          ),
                        ],
                      ),
                    ),
                  )
                : _slidingSheet(),
          ),
        ],
      ),
    );
  }

  Widget _slidingSheet() {
    final content = _column(
      Padding(
        padding: EdgeInsets.only(
          top: AppSpacing.lg,
          bottom: sheetSlivers.isEmpty ? AppSpacing.xxxl : 0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (inTurn == null)
              ...sheet
            else
              InTurn(key: ValueKey(inTurn), atOnce: 4, children: sheet),
            if (sheetSlivers.isEmpty) const BarSpace(),
          ],
        ),
      ),
    );
    return QuietRefresh(
      onRefresh: onRefresh!,
      showsWork: showsWork,
      child: CustomScrollView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        // The page lies over the foot of the hills.
        paintOrder: SliverPaintOrder.lastIsTop,
        slivers: [
          SliverToBoxAdapter(
            child: OverHills(
              height: hillsBelow,
              behind: hillsBehind,
              child: OnSky(
                child: SkeletonReveal(child: _column(hero!)),
              ),
            ),
          ),
          if (sheetSlivers.isNotEmpty)
            _longSheet(content)
          else
            // At least down to the bottom of the screen, however little is on it.
            SliverLayoutBuilder(
              builder: (_, box) => SliverToBoxAdapter(
                child: Container(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0,
                      box.viewportMainAxisExtent - box.precedingScrollExtent,
                    ),
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: _corners,
                  ),
                  child: ClipRRect(
                    borderRadius: _corners,
                    child: SkeletonReveal(
                      ground: AppColors.canvas,
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _longSheet(Widget start) => SliverLayoutBuilder(
        builder: (_, box) => DecoratedSliver(
          decoration: const BoxDecoration(
            color: AppColors.canvas,
            borderRadius: _corners,
          ),
          sliver: SliverPadding(
            padding: EdgeInsets.symmetric(
              horizontal: math.max(0, (box.crossAxisExtent - maxWidth) / 2),
            ),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(child: start),
                ...sheetSlivers,
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.xxxl),
                ),
                const SliverToBoxAdapter(child: BarSpace()),
                // Down to the bottom of the screen, however little there is.
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      );
}

/// What scrolls off the page goes softly, not at a line.
class _TopFade extends StatelessWidget {
  const _TopFade();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.canvas, AppColors.canvasClear],
          ),
        ),
      );
}

/// Page title on the sky, with room for a back button and actions.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.trailing,
    this.leading,
    this.corner,
  }) : assert(
          title != null || titleWidget != null,
          'Provide either title or titleWidget',
        );

  final String? title;
  final Widget? titleWidget;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;

  /// In the corner of the page, after the search.
  final Widget? corner;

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
          AppSpacing.sm,
          trailing == null && search == null ? AppSpacing.lg : AppSpacing.sm,
          AppSpacing.xs,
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
            if (corner != null) corner!,
          ],
        ),
      ),
    );
  }
}
