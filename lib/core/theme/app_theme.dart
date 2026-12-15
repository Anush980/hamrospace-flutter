import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hamrospace/core/theme/app_palette.dart';

/// Radii from the design system: 12 controls, 20 cards, 999 chips.
/// Primary buttons use 14 on mobile (as in the mobile screens).
class AppRadii {
  const AppRadii._();
  static const double control = 12;
  static const double button = 14;
  static const double card = 20;
  static const double pill = 999;
}

class AppSpacing {
  const AppSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppTheme {
  const AppTheme._();

  // Built once: rebuilding ThemeData during a theme transition causes jank
  // and re-resolves Google Fonts on every frame.
  static final ThemeData light = _build(AppPalette.light, Brightness.light);
  static final ThemeData dark = _build(AppPalette.dark, Brightness.dark);

  static ThemeData _build(AppPalette p, Brightness brightness) {
    TextStyle font(double size, double lineHeight, FontWeight weight,
            {Color? color, double letterSpacing = 0}) =>
        GoogleFonts.plusJakartaSans(
          fontSize: size,
          height: lineHeight / size,
          fontWeight: weight,
          color: color ?? p.body,
          letterSpacing: letterSpacing,
        );

    // Type scale from the design system.
    final textTheme = TextTheme(
      displayLarge: font(36, 44, FontWeight.w800, color: p.ink, letterSpacing: -0.8),
      headlineLarge: font(28, 36, FontWeight.w800, color: p.ink, letterSpacing: -0.5),
      headlineMedium: font(24, 32, FontWeight.w800, color: p.ink, letterSpacing: -0.4),
      titleLarge: font(20, 28, FontWeight.w700, color: p.ink),
      titleMedium: font(16, 24, FontWeight.w700, color: p.ink),
      titleSmall: font(14, 20, FontWeight.w700, color: p.ink),
      bodyLarge: font(16, 26, FontWeight.w500),
      bodyMedium: font(14, 22, FontWeight.w500),
      bodySmall: font(13, 20, FontWeight.w500, color: p.muted),
      labelLarge: font(16, 24, FontWeight.w700),
      labelMedium: font(13, 18, FontWeight.w700, color: p.ink),
      labelSmall: font(12, 16, FontWeight.w700, color: p.muted, letterSpacing: 1.2),
    );

    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.primary,
      onPrimary: Colors.white,
      primaryContainer: p.primarySoft,
      onPrimaryContainer: p.primarySoftText,
      secondary: p.ink,
      onSecondary: p.canvas,
      error: p.error,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.ink,
      outline: p.inputBorder,
      outlineVariant: p.line,
    );

    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: c, width: w),
        );

    final buttonShape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.button));

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvas,
      canvasColor: p.canvas,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: [p],
      dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surface,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: textTheme.bodyMedium?.copyWith(color: p.muted),
        errorStyle: textTheme.bodySmall?.copyWith(color: p.error, fontSize: 12),
        border: border(p.inputBorder),
        enabledBorder: border(p.inputBorder),
        focusedBorder: border(p.ink, 1.5),
        errorBorder: border(p.error),
        focusedErrorBorder: border(p.error, 1.5),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.ink,
        selectionColor: p.ink.withValues(alpha: 0.18),
        selectionHandleColor: p.ink,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: p.primaryDisabled,
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          minimumSize: const Size.fromHeight(48),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          side: BorderSide(color: brightness == Brightness.light ? p.ink : p.inputBorder),
          minimumSize: const Size.fromHeight(48),
          shape: buttonShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          minimumSize: const Size(44, 44),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 14),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.primary : Colors.transparent,
        ),
        side: BorderSide(color: p.inputBorder, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: p.primarySoft,
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
              size: 24,
              color: s.contains(WidgetState.selected) ? p.accent : p.muted,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith((s) => GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: s.contains(WidgetState.selected) ? p.accent : p.muted,
            )),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: p.canvas),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.control)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    );
  }
}
