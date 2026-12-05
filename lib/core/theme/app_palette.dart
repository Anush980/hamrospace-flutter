import 'package:flutter/material.dart';

/// Central design tokens. Screens never use raw hex colours; they read these
/// via `context.palette`.
///
/// LIGHT values come from the "Design system" board.
/// DARK values come from the dark screens (Home/Inbox/Detail/Appearance).
/// Tokens marked (derived) have no explicit value in the reference and were
/// chosen to match the dark scheme.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.line,
    required this.inputBorder,
    required this.ink,
    required this.body,
    required this.muted,
    required this.primary,
    required this.primaryPressed,
    required this.primaryDisabled,
    required this.primarySoft,
    required this.primarySoftText,
    required this.accent,
    required this.verified,
    required this.verifiedBg,
    required this.error,
    required this.placeholder,
    required this.mapBg,
    required this.mapPark,
    required this.shadow,
    required this.star,
    required this.bookmark,
  });

  final Color canvas; // page background
  final Color surface; // cards, inputs, nav bar
  final Color surfaceAlt; // tags
  final Color line; // borders, dividers
  final Color inputBorder;
  final Color ink; // headings
  final Color body; // body text
  final Color muted; // secondary text
  final Color primary; // buttons, pins (Crimson 600)
  final Color primaryPressed;
  final Color primaryDisabled;
  final Color primarySoft; // tints, selected chips
  final Color primarySoftText;
  final Color accent; // links / text-level primary (brighter in dark)
  final Color verified;
  final Color verifiedBg;
  final Color error;
  final Color placeholder; // image placeholder
  final Color mapBg;
  final Color mapPark;
  final Color shadow;
  final Color star; // rating stars
  final Color bookmark; // saved / bookmarked icons

  static const light = AppPalette(
    canvas: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF7F7F7),
    line: Color(0xFFEBEBEB),
    inputBorder: Color(0xFFD0D0D0),
    ink: Color(0xFF222222),
    body: Color(0xFF484848),
    muted: Color(0xFF717171),
    primary: Color(0xFFC8102E),
    primaryPressed: Color(0xFFA60D25),
    primaryDisabled: Color(0xFFE8B8BF),
    primarySoft: Color(0xFFFDECEF),
    primarySoftText: Color(0xFFA60D25),
    accent: Color(0xFFC8102E),
    verified: Color(0xFF0E8F5B),
    verifiedBg: Color(0xFFE6F5EE),
    error: Color(0xFFB3261E),
    placeholder: Color(0xFFEBEBEB),
    mapBg: Color(0xFFEDEDED),
    mapPark: Color(0xFFDDEBD9),
    shadow: Color(0x14000000),
    star: Color(0xFFF5A623),
    bookmark: Color(0xFFFFFFFF),
  );

  static const dark = AppPalette(
    canvas: Color(0xFF121216),
    surface: Color(0xFF1C1C23),
    surfaceAlt: Color(0xFF23232B),
    line: Color(0xFF2D2D37),
    inputBorder: Color(0xFF3A3A45),
    ink: Color(0xFFF5F5F7),
    body: Color(0xFFB8B9C6),
    muted: Color(0xFF8D8E9C),
    primary: Color(0xFFC8102E),
    primaryPressed: Color(0xFFA60D25),
    primaryDisabled: Color(0xFF5A2A32), // (derived)
    primarySoft: Color(0xFF3A1C22),
    primarySoftText: Color(0xFFFF7A8A),
    accent: Color(0xFFFF5A6E),
    verified: Color(0xFF5FD3B8),
    verifiedBg: Color(0xFF12332C),
    error: Color(0xFFFF8A80), // (derived)
    placeholder: Color(0xFF2A2A33),
    mapBg: Color(0xFF1E2024), // (derived)
    mapPark: Color(0xFF1F2B25), // (derived)
    shadow: Color(0x0F000000),
    star: Color(0xFFFFB84D), // (derived)
    bookmark: Color(0xFFFFFFFF), // neutral, matches the photo overlay icons
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return t < 0.5 ? this : other;
  }
}

extension PaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
