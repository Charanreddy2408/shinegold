import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_page_transitions.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

class AppTheme {
  AppTheme._();

  static final ThemeData _latin = _build(tallScript: false);
  static final ThemeData _tall = _build(tallScript: true);

  static ThemeData get app => _latin;

  static ThemeData forLocale(Locale locale) =>
      const {'te', 'kn'}.contains(locale.languageCode) ? _tall : _latin;

  static OutlinedBorder shape(double radius, {BorderSide side = BorderSide.none}) =>
      kIsWeb
          ? _WebShape(borderRadius: BorderRadius.circular(radius), side: side)
          : RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(radius),
              side: side,
            );

  /// The same theme for anything that sits on the sky: a touch darker where
  /// text is quiet, because the sky has more colour than the page.
  static ThemeData onSky(ThemeData theme) {
    final text = theme.textTheme;
    TextStyle? soft(TextStyle? style) =>
        style?.copyWith(color: AppColors.onSkySoft);
    return theme.copyWith(
      textTheme: text.copyWith(
        bodyMedium: soft(text.bodyMedium),
        bodySmall: soft(text.bodySmall),
        labelMedium: soft(text.labelMedium),
        labelSmall: soft(text.labelSmall),
      ),
      iconTheme: const IconThemeData(color: AppColors.onSky),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: AppColors.leaf,
        linearTrackColor: Colors.white.withValues(alpha: 0.6),
      ),
    );
  }

  static ThemeData _build({required bool tallScript}) {
    final text = AppTypography.build(tallScript: tallScript);
    const hairline = BorderSide(color: AppColors.hairline);
    final control = shape(AppSpacing.radiusMd);
    const buttonSize = Size(AppSpacing.touchTarget, AppSpacing.buttonHeight);
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.xl,
      vertical: AppSpacing.md,
    );

    OutlineInputBorder field(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.canvas,
      fontFamily: AppTypography.family,
      fontFamilyFallback: AppTypography.fallback,
      textTheme: text,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: AppPageTransitions.theme,
      colorScheme: const ColorScheme.light(
        primary: AppColors.leaf,
        onPrimary: Colors.white,
        primaryContainer: AppColors.leafSoft,
        onPrimaryContainer: AppColors.leafDeep,
        secondary: AppColors.leaf,
        onSecondary: Colors.white,
        secondaryContainer: AppColors.leafSoft,
        onSecondaryContainer: AppColors.leafDeep,
        tertiary: AppColors.sun,
        onTertiary: AppColors.ink,
        tertiaryContainer: AppColors.sunSoft,
        onTertiaryContainer: AppColors.ink,
        surface: AppColors.surfaceCard,
        onSurface: AppColors.ink,
        onSurfaceVariant: AppColors.textSecondary,
        error: AppColors.error,
        onError: Colors.white,
        errorContainer: AppColors.errorSoft,
        onErrorContainer: AppColors.error,
        outline: AppColors.field,
        outlineVariant: AppColors.hairline,
        surfaceTint: Colors.transparent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvas,
        foregroundColor: AppColors.ink,
        titleTextStyle: text.titleLarge,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape(AppSpacing.radiusLg, side: hairline),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surfaceCard,
        indicatorColor: AppColors.leafSoft,
        indicatorShape: shape(AppSpacing.radiusLg),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        height: AppSpacing.navBarHeight,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelSmall?.copyWith(
            fontSize: 12,
            color: selected ? AppColors.leaf : AppColors.textMuted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? AppColors.leaf
                : AppColors.textMuted,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceCard,
        selectedColor: AppColors.sun,
        disabledColor: AppColors.surfaceSunken,
        labelStyle: text.labelMedium?.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.ink
                : AppColors.textSecondary,
          ),
        ),
        secondaryLabelStyle: text.labelMedium?.copyWith(color: AppColors.ink),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.sm,
        ),
        shape: shape(AppSpacing.radiusMd, side: hairline),
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
          textStyle: WidgetStatePropertyAll(text.labelMedium),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.sun
                : AppColors.surfaceCard,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.ink
                : AppColors.textSecondary,
          ),
          side: const WidgetStatePropertyAll(hairline),
          shape: WidgetStatePropertyAll(control),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.sun,
          foregroundColor: AppColors.ink,
          iconColor: AppColors.ink,
          disabledBackgroundColor: AppColors.surfaceSunken,
          disabledForegroundColor: AppColors.textMuted,
          elevation: 0,
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: control,
          textStyle: text.titleMedium,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.leaf,
          backgroundColor: AppColors.surfaceCard,
          minimumSize: buttonSize,
          padding: buttonPadding,
          side: const BorderSide(color: AppColors.field),
          shape: control,
          textStyle: text.titleMedium,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.leaf,
          minimumSize: const Size.square(AppSpacing.touchTarget),
          shape: control,
          textStyle: text.titleSmall,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size.square(AppSpacing.touchTarget),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.sun,
        foregroundColor: AppColors.ink,
        elevation: 3,
        highlightElevation: 3,
        shape: shape(AppSpacing.radiusLg),
        extendedTextStyle: text.titleMedium,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceCard,
        contentPadding: const EdgeInsets.all(AppSpacing.lg),
        border: field(AppColors.field),
        enabledBorder: field(AppColors.field),
        focusedBorder: field(AppColors.leaf, 2),
        errorBorder: field(AppColors.error),
        focusedErrorBorder: field(AppColors.error, 2),
        labelStyle: text.bodyMedium,
        floatingLabelStyle: text.bodyMedium?.copyWith(color: AppColors.leaf),
        hintStyle: text.bodyMedium?.copyWith(color: AppColors.textMuted),
        errorStyle: text.bodySmall?.copyWith(color: AppColors.error),
        errorMaxLines: 3,
        helperMaxLines: 3,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceCard,
        modalBarrierColor: Color(0x8014251B),
        elevation: 0,
        dragHandleColor: AppColors.field,
        dragHandleSize: Size(36, 4),
        clipBehavior: Clip.antiAlias,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusXl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceCard,
        shape: shape(AppSpacing.radiusXl),
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.hairline,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.leaf,
        linearTrackColor: AppColors.leafSoft,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceCard,
        contentTextStyle: text.titleSmall,
        actionTextColor: AppColors.leaf,
        behavior: SnackBarBehavior.floating,
        elevation: 8,
        shape: shape(AppSpacing.radiusLg),
      ),
      tooltipTheme: TooltipThemeData(
        textStyle: text.bodySmall?.copyWith(color: Colors.white),
        decoration: ShapeDecoration(
          color: AppColors.ink,
          shape: shape(AppSpacing.radiusSm),
        ),
      ),
      focusColor: AppColors.leaf.withValues(alpha: 0.12),
      splashFactory: InkRipple.splashFactory,
    );
  }
}

/// Flutter on the web paints a gradient on this shape in the wrong place, so
/// there it fills a path instead of asking for the shape itself.
class _WebShape extends RoundedSuperellipseBorder {
  const _WebShape({super.side, super.borderRadius});

  _WebShape._of(RoundedSuperellipseBorder shape)
      : super(side: shape.side, borderRadius: shape.borderRadius);

  @override
  bool get preferPaintInterior => false;

  static ShapeBorder? _same(ShapeBorder? shape) =>
      shape is RoundedSuperellipseBorder ? _WebShape._of(shape) : shape;

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      _same(super.lerpFrom(a, t));

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => _same(super.lerpTo(b, t));

  @override
  RoundedSuperellipseBorder copyWith({
    BorderSide? side,
    BorderRadiusGeometry? borderRadius,
  }) =>
      _WebShape(
        side: side ?? this.side,
        borderRadius: borderRadius ?? this.borderRadius,
      );
}
