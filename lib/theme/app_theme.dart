import 'package:flutter/material.dart';

/// Charte graphique PlantDoctor AI.
/// Couleurs inspirées du végétal : vert forêt (principal), vert feuille
/// (secondaire), sable (accent). Police : Poppins (licence OFL).
/// Palette resserrée (alignée sur la maquette Figma « Design v2 ») :
/// chaque rôle a une seule teinte, au lieu des teintes voisines générées.
class AppColors {
  static const forest = Color(0xFF1E5631);
  static const forestDeep = Color(0xFF153D26);
  static const leaf = Color(0xFF7CB342);
  static const sand = Color(0xFFE9C46A);
  static const paper = Color(0xFFF5F7F1);
  static const night = Color(0xFF0F1A12);

  // Clair
  static const ink = Color(0xFF18291E); // texte principal
  static const inkSoft = Color(0xFF536458); // texte secondaire
  static const leafSurface = Color(0xFFDCEBD6); // conteneur vert
  static const sprout = Color(0xFFD4E8BA); // conteneur secondaire
  static const sandSurface = Color(0xFFFAEECF); // conteneur sable
  static const sandInk = Color(0xFF5D471C);
  static const line = Color(0xFFDDE6D7); // contours discrets

  // Sombre
  static const nightCard = Color(0xFF18261B);
  static const nightBar = Color(0xFF142017);
  static const nightInk = Color(0xFFECF4E9);
}

ThemeData buildAppTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.forest,
    brightness: b,
  ).copyWith(
    primary: dark ? const Color(0xFF8FD19E) : AppColors.forest,
    onPrimary: dark ? const Color(0xFF0A3818) : Colors.white,
    primaryContainer: dark ? const Color(0xFF1F4A2C) : AppColors.leafSurface,
    onPrimaryContainer: dark ? const Color(0xFFCDEBD3) : AppColors.forestDeep,
    secondary: dark ? const Color(0xFFB5DB8A) : const Color(0xFF4E7D2A),
    onSecondary: dark ? const Color(0xFF1C3507) : Colors.white,
    secondaryContainer: dark ? const Color(0xFF2B4419) : AppColors.sprout,
    onSecondaryContainer: dark ? const Color(0xFFD4E8BA) : AppColors.forestDeep,
    tertiary: dark ? AppColors.sand : const Color(0xFF795800),
    onTertiary: dark ? const Color(0xFF3F2E00) : Colors.white,
    tertiaryContainer: dark ? const Color(0xFF3A2F14) : AppColors.sandSurface,
    onTertiaryContainer: dark ? const Color(0xFFF6DFA6) : AppColors.sandInk,
    surface: dark ? AppColors.night : AppColors.paper,
    onSurface: dark ? AppColors.nightInk : AppColors.ink,
    onSurfaceVariant: dark ? const Color(0xFFB4C4B6) : AppColors.inkSoft,
    outline: dark ? const Color(0xFF7E8E80) : const Color(0xFF7A8A7C),
    outlineVariant: dark ? const Color(0xFF2C3B2F) : AppColors.line,
    surfaceContainerLowest: dark ? const Color(0xFF0A120C) : Colors.white,
    surfaceContainerLow: dark ? AppColors.nightBar : const Color(0xFFF0F4EC),
    surfaceContainer: dark ? AppColors.nightCard : const Color(0xFFE8EFE4),
    surfaceContainerHigh:
        dark ? const Color(0xFF1D2C20) : const Color(0xFFE6EDE2),
    surfaceContainerHighest:
        dark ? const Color(0xFF233326) : const Color(0xFFE4EAE0),
  );
  final base =
      ThemeData(colorScheme: scheme, useMaterial3: true, brightness: b);
  final text = base.textTheme
      .apply(fontFamily: 'Poppins', fontFamilyFallback: const ['AppSans']);

  return base.copyWith(
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      // Petits textes agrandis d'un cran (lisibilité au champ, en plein soleil).
      bodySmall: text.bodySmall?.copyWith(fontSize: 13, height: 1.35),
      labelMedium: text.labelMedium?.copyWith(fontSize: 13),
      labelSmall: text.labelSmall?.copyWith(fontSize: 12),
    ),
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: text.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700, color: scheme.onSurface),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? AppColors.nightCard : Colors.white,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        disabledBackgroundColor:
            dark ? const Color(0xFF233326) : const Color(0xFFE4EAE0),
        disabledForegroundColor:
            dark ? const Color(0xFF7E8E80) : const Color(0xFF58695A),
        textStyle: const TextStyle(
            fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? AppColors.nightCard : Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? AppColors.nightBar : Colors.white,
      indicatorColor: scheme.primaryContainer,
      indicatorShape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          size: 21,
          color: s.contains(WidgetState.selected)
              ? scheme.onPrimaryContainer
              : scheme.onSurfaceVariant)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) {
        final on = s.contains(WidgetState.selected);
        return TextStyle(
            fontFamily: 'Poppins',
            fontSize: 11.5,
            letterSpacing: -0.2, // 5 emplacements : « Statistiques » doit tenir
            fontWeight: on ? FontWeight.w600 : FontWeight.w500,
            color: on ? scheme.primary : scheme.onSurfaceVariant);
      }),
    ),
    badgeTheme: BadgeThemeData(
        backgroundColor: scheme.primary, textColor: scheme.onPrimary),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.linux: ZoomPageTransitionsBuilder(),
      TargetPlatform.windows: ZoomPageTransitionsBuilder(),
    }),
  );
}
