import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../providers/farm_data.dart';
import '../providers/saved_data.dart';
import '../motion/rise.dart';
import 'animated_loading.dart';
import 'app_background.dart';
import 'farm_row.dart';
import 'quiet_refresh.dart';
import 'sky_field.dart';
import 'saved_notice.dart';
import 'not_on_yet.dart';
import 'shine_empty_state.dart';

/// A page with one thing on it from the server: saved data at once, a fresh
/// copy behind it, pull down to refresh, and a plain word when there is nothing
/// yet.
///
/// [main] decides what the page waits for. [also] is loaded with it and shows
/// up when it comes.
class SavedPage<T> extends ConsumerStatefulWidget {
  const SavedPage({
    super.key,
    this.title,
    this.subtitle,
    this.header,
    this.isTab = false,
    required this.main,
    this.also = const [],
    required this.children,
    this.hero,
    this.empty,
    this.skeleton,
    this.bottom,
    this.notYet,
    this.showsWork = false,
  });

  final String? title;
  final String? subtitle;

  /// Instead of [title], for the home page.
  final Widget? header;

  /// A tab has no way back.
  final bool isTab;
  final SavedProvider<T> main;
  final List<SavedProvider<Object?>> also;
  final List<Widget> Function(BuildContext context, T data) children;

  /// What the page opens with, on the sky above the sheet.
  final Widget Function(BuildContext context, T data)? hero;

  /// What to show instead of [children] when there is nothing in the data.
  final Widget? Function(BuildContext context, T data)? empty;

  /// The page's own shape while it loads the very first time.
  final Widget? skeleton;

  /// The one main button, always in reach.
  final Widget? Function(BuildContext context, T data)? bottom;

  /// What to say when the server does not have this part yet.
  final String? notYet;

  /// See [QuietRefresh.showsWork].
  final bool showsWork;

  @override
  ConsumerState<SavedPage<T>> createState() => _SavedPageState<T>();
}

class _SavedPageState<T> extends ConsumerState<SavedPage<T>> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final provider in [widget.main, ...widget.also]) {
        unawaited(ref.read(provider.notifier).ensure());
      }
    });
  }

  Future<void> _refresh() => Future.wait([
        for (final provider in [widget.main, ...widget.also])
          ref.read(provider.notifier).refresh(),
      ]);

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(widget.main);
    final data = saved.data;
    final nothing = data == null
        ? (saved.isFirstLoad
            ? null
            : widget.notYet != null && NotOnYet.isWhy(saved.error)
                ? NotOnYet(title: widget.notYet!, onRetry: _refresh)
                : ShineEmptyState.error(
                    context: context,
                    message: formatApiError(saved.error ?? ''),
                    error: saved.error,
                    onRetry: _refresh,
                  ))
        : widget.empty?.call(context, data);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      bottomNavigationBar:
          data == null ? null : widget.bottom?.call(context, data),
      body: _body(context, saved, data, nothing),
    );
  }

  Widget _body(
    BuildContext context,
    Saved<T> saved,
    T? data,
    Widget? nothing,
  ) {
    final header = widget.header ??
        PageHeader(
          title: widget.title,
          subtitle: widget.subtitle,
          leading: widget.isTab ? null : const BackButton(),
        );
    if (widget.hero != null && (data != null || saved.isFirstLoad)) {
      return AppBackground.hero(
        header: header,
        onRefresh: _refresh,
        showsWork: widget.showsWork,
        hero: data == null ? const HeroSkeleton() : widget.hero!(context, data),
        sheet: [
          SavedNotice(saved: saved, onRetry: _refresh),
          if (data == null)
            ShineShimmer(child: widget.skeleton ?? const RowsSkeleton())
          else
            ...Rise.all(widget.children(context, data)),
        ],
      );
    }
    return AppBackground(
      header: header,
      child: QuietRefresh(
        onRefresh: _refresh,
        showsWork: widget.showsWork,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.sm)),
            SliverToBoxAdapter(
              child: SavedNotice(saved: saved, onRetry: _refresh),
            ),
            if (saved.isFirstLoad)
              SliverToBoxAdapter(
                child: ShineShimmer(
                  child: widget.skeleton ?? const RowsSkeleton(),
                ),
              )
            else if (nothing != null || data == null)
              SliverFillRemaining(hasScrollBody: false, child: nothing)
            else
              SliverList.list(
                children: Rise.all(widget.children(context, data)),
              ),
            const SliverToBoxAdapter(
              child: SizedBox(height: AppSpacing.xxxl),
            ),
          ],
        ),
      ),
    );
  }
}

/// A list on its way. Put it in a [ShineShimmer].
class RowsSkeleton extends StatelessWidget {
  const RowsSkeleton({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return RowGroup(
      children: [
        for (var i = 0; i < count; i++)
          // As high as a FarmRow, so nothing shifts when it comes.
          Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              spacing: AppSpacing.lg,
              children: [
                const SkeletonBone.mark(48),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonLine(style: text.titleMedium, width: 140),
                      SkeletonLine(style: text.bodyMedium, width: 88),
                    ],
                  ),
                ),
                SkeletonLine(style: text.titleMedium, width: 56),
              ],
            ),
          ),
      ],
    );
  }
}
