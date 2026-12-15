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
    required this.verifiedHost,
    required this.verifiedHostBg,
    required this.error,
    required this.placeholder,
    required this.mapBg,
    required this.mapPark,
    required this.shadow,
    required this.star,
    required this.bookmark,
    required this.iconContainer,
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
  final Color verifiedHost; // verified-host badge (professional blue)
  final Color verifiedHostBg;
  final Color error;
  final Color placeholder; // image placeholder
  final Color mapBg;
  final Color mapPark;
  final Color shadow;
  final Color star; // rating stars
  final Color bookmark; // saved / bookmarked icons
  final Color iconContainer; // neutral container behind list/menu icons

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
    verifiedHost: Color(0xFF0B57D0),
    verifiedHostBg: Color(0xFFE8F0FE),
    error: Color(0xFFB3261E),
    placeholder: Color(0xFFEBEBEB),
    mapBg: Color(0xFFEDEDED),
    mapPark: Color(0xFFDDEBD9),
    shadow: Color(0x14000000),
    star: Color(0xFFF5A623),
    bookmark: Color(0xFFFFFFFF),
    iconContainer: Color(0xFFF0F1F4),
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
    verifiedHost: Color(0xFF8AB4F8),
    verifiedHostBg: Color(0xFF17273D), // (derived)
    error: Color(0xFFFF8A80), // (derived)
    placeholder: Color(0xFF2A2A33),
    mapBg: Color(0xFF1E2024), // (derived)
    mapPark: Color(0xFF1F2B25), // (derived)
    shadow: Color(0x0F000000),
    star: Color(0xFFFFB84D), // (derived)
    bookmark: Color(0xFFFFFFFF), // neutral, matches the photo overlay icons
    iconContainer: Color(0xFF23262E),
  );

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? line,
    Color? inputBorder,
    Color? ink,
    Color? body,
    Color? muted,
    Color? primary,
    Color? primaryPressed,
    Color? primaryDisabled,
    Color? primarySoft,
    Color? primarySoftText,
    Color? accent,
    Color? verified,
    Color? verifiedBg,
    Color? verifiedHost,
    Color? verifiedHostBg,
    Color? error,
    Color? placeholder,
    Color? mapBg,
    Color? mapPark,
    Color? shadow,
    Color? star,
    Color? bookmark,
    Color? iconContainer,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      line: line ?? this.line,
      inputBorder: inputBorder ?? this.inputBorder,
      ink: ink ?? this.ink,
      body: body ?? this.body,
      muted: muted ?? this.muted,
      primary: primary ?? this.primary,
      primaryPressed: primaryPressed ?? this.primaryPressed,
      primaryDisabled: primaryDisabled ?? this.primaryDisabled,
      primarySoft: primarySoft ?? this.primarySoft,
      primarySoftText: primarySoftText ?? this.primarySoftText,
      accent: accent ?? this.accent,
      verified: verified ?? this.verified,
      verifiedBg: verifiedBg ?? this.verifiedBg,
      verifiedHost: verifiedHost ?? this.verifiedHost,
      verifiedHostBg: verifiedHostBg ?? this.verifiedHostBg,
      error: error ?? this.error,
      placeholder: placeholder ?? this.placeholder,
      mapBg: mapBg ?? this.mapBg,
      mapPark: mapPark ?? this.mapPark,
      shadow: shadow ?? this.shadow,
      star: star ?? this.star,
      bookmark: bookmark ?? this.bookmark,
      iconContainer: iconContainer ?? this.iconContainer,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    if (identical(this, other)) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      canvas: c(canvas, other.canvas),
      surface: c(surface, other.surface),
      surfaceAlt: c(surfaceAlt, other.surfaceAlt),
      line: c(line, other.line),
      inputBorder: c(inputBorder, other.inputBorder),
      ink: c(ink, other.ink),
      body: c(body, other.body),
      muted: c(muted, other.muted),
      primary: c(primary, other.primary),
      primaryPressed: c(primaryPressed, other.primaryPressed),
      primaryDisabled: c(primaryDisabled, other.primaryDisabled),
      primarySoft: c(primarySoft, other.primarySoft),
      primarySoftText: c(primarySoftText, other.primarySoftText),
      accent: c(accent, other.accent),
      verified: c(verified, other.verified),
      verifiedBg: c(verifiedBg, other.verifiedBg),
      verifiedHost: c(verifiedHost, other.verifiedHost),
      verifiedHostBg: c(verifiedHostBg, other.verifiedHostBg),
      error: c(error, other.error),
      placeholder: c(placeholder, other.placeholder),
      mapBg: c(mapBg, other.mapBg),
      mapPark: c(mapPark, other.mapPark),
      shadow: c(shadow, other.shadow),
      star: c(star, other.star),
      bookmark: c(bookmark, other.bookmark),
      iconContainer: c(iconContainer, other.iconContainer),
    );
  }
}

extension PaletteContext on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
