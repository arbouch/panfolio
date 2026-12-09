import 'package:flutter/material.dart';

import '../../domain/entities/app_settings.dart';
import 'app_tokens.dart';

class AppTheme {
  static ThemeData light() => _build(AppColors.light, Brightness.light);

  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppPalette palette, Brightness brightness) {
    final scheme = _scheme(palette, brightness);
    final textTheme = _textTheme(palette);

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      canvasColor: palette.background,
      fontFamily: AppFonts.body,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: [palette],
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkRipple.splashFactory,
    );

    final buttonShape = WidgetStatePropertyAll<OutlinedBorder>(
      const StadiumBorder(),
    );
    final buttonText = WidgetStatePropertyAll<TextStyle?>(textTheme.labelLarge);
    final buttonPadding = WidgetStatePropertyAll<EdgeInsetsGeometry>(
      const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: 14),
    );
    final buttonSize = WidgetStatePropertyAll<Size>(const Size(48, 48));

    return base.copyWith(
      appBarTheme: AppBarThemeData(
        backgroundColor: palette.background,
        foregroundColor: palette.ink,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: AppSpacing.screen,
        toolbarHeight: 64,
        titleTextStyle: textTheme.headlineMedium,
        iconTheme: IconThemeData(color: palette.ink, size: 22),
        actionsIconTheme: IconThemeData(color: palette.ink, size: 22),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        surfaceTintColor: AppColors.transparent,
        shadowColor: AppColors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: palette.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return palette.surfaceMuted;
            }
            if (states.contains(WidgetState.pressed) ||
                states.contains(WidgetState.hovered)) {
              return _pressed(palette, palette.accent);
            }
            return palette.accent;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) return palette.muted;
            return palette.onAccent;
          }),
          overlayColor: WidgetStatePropertyAll(
            palette.onAccent.withValues(alpha: 0.12),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStatePropertyAll(palette.surface),
          foregroundColor: WidgetStatePropertyAll(palette.ink),
          side: WidgetStatePropertyAll(BorderSide(color: palette.border)),
          overlayColor: WidgetStatePropertyAll(
            palette.ink.withValues(alpha: 0.06),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: buttonSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
          backgroundColor: const WidgetStatePropertyAll(AppColors.transparent),
          foregroundColor: WidgetStatePropertyAll(palette.ink),
          side: WidgetStatePropertyAll(BorderSide(color: palette.borderStrong)),
          overlayColor: WidgetStatePropertyAll(
            palette.ink.withValues(alpha: 0.06),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          ),
          shape: buttonShape,
          textStyle: WidgetStatePropertyAll(
            textTheme.labelLarge?.copyWith(color: palette.primary),
          ),
          foregroundColor: WidgetStatePropertyAll(palette.primary),
          overlayColor: WidgetStatePropertyAll(
            palette.primary.withValues(alpha: 0.08),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
          iconSize: const WidgetStatePropertyAll(22),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(10)),
          foregroundColor: WidgetStatePropertyAll(palette.ink),
          overlayColor: WidgetStatePropertyAll(
            palette.primary.withValues(alpha: 0.08),
          ),
          shape: const WidgetStatePropertyAll(CircleBorder()),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.accent,
        foregroundColor: palette.onAccent,
        splashColor: palette.onAccent.withValues(alpha: 0.16),
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const CircleBorder(),
        sizeConstraints: const BoxConstraints.tightFor(width: 56, height: 56),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: palette.muted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: palette.muted),
        floatingLabelStyle: textTheme.labelMedium?.copyWith(
          color: palette.muted,
        ),
        prefixIconColor: palette.muted,
        suffixIconColor: palette.muted,
        iconColor: palette.muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: palette.primary, width: 2),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: palette.border.withValues(alpha: 0.6)),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
        errorStyle: textTheme.bodySmall?.copyWith(color: scheme.error),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surface,
        selectedColor: palette.primarySoft,
        disabledColor: palette.surfaceMuted,
        checkmarkColor: palette.primary,
        deleteIconColor: palette.muted,
        side: BorderSide(color: palette.border),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
        labelStyle: textTheme.labelMedium?.copyWith(color: palette.ink),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: palette.onPrimarySoft,
        ),
        brightness: brightness,
        elevation: 0,
        pressElevation: 0,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(44, 44)),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
          ),
          textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.primary;
            }
            return palette.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.onPrimary;
            }
            return palette.muted;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: palette.border)),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.primary;
          return AppColors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(palette.onPrimary),
        side: BorderSide(color: palette.borderStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        visualDensity: VisualDensity.standard,
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.onPrimary;
          return palette.surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return palette.surfaceMuted;
          }
          if (states.contains(WidgetState.selected)) return palette.primary;
          return palette.surfaceMuted;
        }),
        trackOutlineColor: WidgetStatePropertyAll(palette.borderStrong),
        overlayColor: WidgetStatePropertyAll(
          palette.primary.withValues(alpha: 0.08),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.primary,
        inactiveTrackColor: palette.surfaceMuted,
        thumbColor: palette.primary,
        overlayColor: palette.primary.withValues(alpha: 0.12),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
        valueIndicatorColor: palette.ink,
        valueIndicatorTextStyle: textTheme.labelMedium?.copyWith(
          color: palette.surface,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.primary,
        linearTrackColor: palette.surfaceMuted,
        circularTrackColor: palette.surfaceMuted,
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBackgroundColor: palette.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        modalElevation: 0,
        showDragHandle: true,
        dragHandleColor: palette.borderStrong,
        dragHandleSize: const Size(40, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        barrierColor: palette.scrim,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.cardLarge),
        ),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.ink,
        textColor: palette.ink,
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall?.copyWith(color: palette.muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xxs,
        ),
        minLeadingWidth: 24,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: palette.ink,
        unselectedLabelColor: palette.muted,
        indicatorColor: palette.accent,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: palette.border,
        labelStyle: textTheme.titleSmall,
        unselectedLabelStyle: textTheme.titleSmall?.copyWith(
          color: palette.muted,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: palette.surface,
        surfaceTintColor: AppColors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.input),
          side: BorderSide(color: palette.border),
        ),
        textStyle: textTheme.bodyMedium,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: palette.ink,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: textTheme.bodySmall?.copyWith(color: palette.surface),
        waitDuration: const Duration(milliseconds: 500),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(palette.borderStrong),
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(AppRadii.pill),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.primary,
        selectionColor: palette.primary.withValues(alpha: 0.22),
        selectionHandleColor: palette.primary,
      ),
      iconTheme: IconThemeData(color: palette.ink, size: 22),
      primaryIconTheme: IconThemeData(color: palette.onPrimary, size: 22),
      dividerColor: palette.border,
      disabledColor: palette.muted.withValues(alpha: 0.5),
      highlightColor: palette.ink.withValues(alpha: 0.04),
      hoverColor: palette.ink.withValues(alpha: 0.04),
      focusColor: palette.primary.withValues(alpha: 0.08),
      splashColor: palette.primary.withValues(alpha: 0.08),
    );
  }

  static ColorScheme _scheme(AppPalette palette, Brightness brightness) {
    return ColorScheme(
      brightness: brightness,
      primary: palette.primary,
      onPrimary: palette.onPrimary,
      primaryContainer: palette.primarySoft,
      onPrimaryContainer: palette.onPrimarySoft,
      secondary: palette.accent,
      onSecondary: palette.onAccent,
      secondaryContainer: palette.accentSoft,
      onSecondaryContainer: palette.onAccentSoft,
      tertiary: palette.fat,
      onTertiary: brightness == Brightness.light
          ? AppColors.white
          : palette.background,
      tertiaryContainer: brightness == Brightness.light
          ? const Color(0xFFEAE3F2)
          : const Color(0xFF3D3145),
      onTertiaryContainer: brightness == Brightness.light
          ? const Color(0xFF3E3155)
          : const Color(0xFFEADFF5),
      error: brightness == Brightness.light
          ? palette.accent
          : const Color(0xFFF08A6A),
      onError: brightness == Brightness.light
          ? palette.onAccent
          : palette.background,
      errorContainer: palette.accentSoft,
      onErrorContainer: palette.onAccentSoft,
      surface: palette.surface,
      onSurface: palette.ink,
      surfaceDim: palette.background,
      surfaceBright: palette.surface,
      surfaceContainerLowest: palette.background,
      surfaceContainerLow: palette.surfaceMuted,
      surfaceContainer: palette.surface,
      surfaceContainerHigh: palette.surfaceMuted,
      surfaceContainerHighest: palette.surfaceMuted,
      onSurfaceVariant: palette.muted,
      outline: palette.borderStrong,
      outlineVariant: palette.border,
      shadow: const Color(0xFF000000),
      scrim: palette.scrim,
      inverseSurface: palette.isDark
          ? const Color(0xFFF4F1EA)
          : const Color(0xFF22302A),
      onInverseSurface: palette.isDark
          ? const Color(0xFF17211B)
          : const Color(0xFFFFFFFF),
      inversePrimary: palette.isDark
          ? const Color(0xFF1E5B3F)
          : const Color(0xFF7BC59A),
      surfaceTint: palette.primary,
    );
  }

  static TextTheme _textTheme(AppPalette palette) {
    TextStyle heading(double size, FontWeight weight, double height) {
      return TextStyle(
        fontFamily: AppFonts.heading,
        fontSize: size,
        height: height,
        letterSpacing: -0.5,
        fontWeight: weight,
        fontVariations: [FontVariation('wght', _axis(weight))],
        color: palette.ink,
        leadingDistribution: TextLeadingDistribution.even,
      );
    }

    TextStyle body(double size, FontWeight weight, double height) {
      return TextStyle(
        fontFamily: AppFonts.body,
        fontSize: size,
        height: height,
        letterSpacing: 0,
        fontWeight: weight,
        fontVariations: [FontVariation('wght', _axis(weight))],
        color: palette.ink,
        leadingDistribution: TextLeadingDistribution.even,
      );
    }

    final label = body(15, FontWeight.w600, 1.3);
    final labelMedium = body(13, FontWeight.w500, 1.3);
    final labelSmall = body(
      12,
      FontWeight.w600,
      1.25,
    ).copyWith(letterSpacing: 1, color: palette.muted);
    final bodySmall = body(
      13,
      FontWeight.w400,
      1.5,
    ).copyWith(color: palette.muted);

    return TextTheme(
      displayLarge: heading(30, FontWeight.w700, 1.12),
      displayMedium: heading(30, FontWeight.w700, 1.12),
      displaySmall: heading(30, FontWeight.w700, 1.12),
      headlineLarge: heading(30, FontWeight.w700, 1.12),
      headlineMedium: heading(21, FontWeight.w700, 1.18),
      headlineSmall: heading(21, FontWeight.w600, 1.2),
      titleLarge: heading(21, FontWeight.w600, 1.2),
      titleMedium: body(17, FontWeight.w600, 1.3),
      titleSmall: body(15, FontWeight.w600, 1.35),
      bodyLarge: body(17, FontWeight.w400, 1.55),
      bodyMedium: body(15, FontWeight.w400, 1.5),
      bodySmall: bodySmall,
      labelLarge: label,
      labelMedium: labelMedium,
      labelSmall: labelSmall,
    );
  }

  static double _axis(FontWeight weight) {
    if (weight == FontWeight.w700 || weight == FontWeight.bold) return 700;
    if (weight == FontWeight.w600) return 600;
    if (weight == FontWeight.w500) return 500;
    return 400;
  }

  static Color _pressed(AppPalette palette, Color base) {
    return Color.alphaBlend(
      (palette.isDark ? palette.background : palette.ink).withValues(
        alpha: palette.isDark ? 0.18 : 0.12,
      ),
      base,
    );
  }
}

extension AppThemeModeX on AppThemeMode {
  ThemeMode get material {
    switch (this) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  String get label {
    switch (this) {
      case AppThemeMode.system:
        return 'System';
      case AppThemeMode.light:
        return 'Light';
      case AppThemeMode.dark:
        return 'Dark';
    }
  }
}
