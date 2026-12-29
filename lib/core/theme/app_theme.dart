import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// The single dark theme of the app.
///
/// Material widgets are used for plumbing only (routes, text input, overlays).
/// The theme removes everything that would show Material's own look: grey
/// surfaces, surface tint, ink ripples, hover and highlight fills.
abstract final class AppTheme {
  /// Status and navigation bars: transparent, with light icons.
  static const SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0x00000000),
    systemNavigationBarDividerColor: Color(0x00000000),
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );

  /// Builds the theme.
  static ThemeData dark({PageTransitionsTheme? pageTransitions}) {
    const transparent = Color(0x00000000);
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.ink,
      onPrimary: AppColors.onWhite,
      secondary: AppColors.ink,
      onSecondary: AppColors.onWhite,
      error: AppColors.ink,
      onError: AppColors.onWhite,
      surface: AppColors.black,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.hairline,
      outlineVariant: AppColors.hairline,
      surfaceTint: transparent,
      shadow: AppColors.black,
      scrim: AppColors.scrim,
      surfaceContainerLowest: AppColors.black,
      surfaceContainerLow: AppColors.black,
      surfaceContainer: AppColors.black,
      surfaceContainerHigh: AppColors.sheet,
      surfaceContainerHighest: AppColors.sheet,
    );
    final text = TextTheme(
      displayLarge: AppText.figureHero,
      displayMedium: AppText.figureLarge,
      displaySmall: AppText.figureMedium,
      headlineLarge: AppText.title,
      headlineMedium: AppText.title,
      headlineSmall: AppText.heading,
      titleLarge: AppText.heading,
      titleMedium: AppText.rowTitle,
      titleSmall: AppText.tileTitle,
      bodyLarge: AppText.field,
      bodyMedium: AppText.body,
      bodySmall: AppText.caption,
      labelLarge: AppText.button,
      labelMedium: AppText.chip,
      labelSmall: AppText.tab,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: AppFonts.ui,
      fontFamilyFallback: const <String>[AppFonts.figures],
      textTheme: text,
      primaryTextTheme: text,
      scaffoldBackgroundColor: AppColors.black,
      canvasColor: AppColors.black,
      cardColor: AppColors.black,
      dividerColor: AppColors.hairline,
      pageTransitionsTheme: pageTransitions,
      splashFactory: NoSplash.splashFactory,
      splashColor: transparent,
      highlightColor: transparent,
      hoverColor: transparent,
      focusColor: transparent,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      dividerTheme: const DividerThemeData(color: AppColors.hairline, thickness: 1, space: 1),
      iconTheme: const IconThemeData(color: AppColors.ink, size: 22),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.ink,
        surfaceTintColor: transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlayStyle,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: transparent,
        surfaceTintColor: transparent,
        elevation: 0,
        modalBarrierColor: AppColors.scrim,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.sheet,
        surfaceTintColor: transparent,
        elevation: 0,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.ink,
        selectionColor: Color(0x40FFFFFF),
        selectionHandleColor: AppColors.ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        isDense: true,
        hintStyle: AppText.field.copyWith(color: AppColors.muted),
      ),
      scrollbarTheme: const ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll<Color>(Color(0x33FFFFFF)),
        thickness: WidgetStatePropertyAll<double>(3),
        radius: Radius.circular(2),
      ),
    );
  }
}
