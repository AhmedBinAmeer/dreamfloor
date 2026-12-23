import 'package:flutter/material.dart';

/// Brand colours, kept in one place so no screen hard-codes a hex value.
/// Screens do not use these directly: they read `context.colors`, which gives
/// the right shade for the light or the dark theme.
class AppColors {
  static const midnight = Color(0xFF0B1026); // dark: app background
  static const navy = Color(0xFF141B3D); // dark: cards, bars, drawer
  static const dreamPurple = Color(0xFF1A1240); // dark: elevated surfaces
  static const neonTeal = Color(0xFF2DE2C4); // primary, buy/up
  static const profitGold = Color(0xFFF5C451); // accent
  static const lossCoral = Color(0xFFFF6B6B); // sell/down
  static const lightText = Color(0xFFEEF0FF);
  static const mutedText = Color(0xFF9AA3C7);
}

/// `context.colors.primary` is short for the current theme's colour scheme.
extension ThemeColors on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
}

/// The app's Material 3 themes. Each role means the same thing in both:
///   primary = buy/up, error = sell/down, secondary = highlight,
///   surfaceContainer = cards and bars.
class AppTheme {
  static ThemeData get dark => _build(
    const ColorScheme.dark(
      primary: AppColors.neonTeal,
      onPrimary: AppColors.midnight,
      secondary: AppColors.profitGold,
      onSecondary: AppColors.midnight,
      error: AppColors.lossCoral,
      onError: AppColors.midnight,
      surface: AppColors.midnight,
      onSurface: AppColors.lightText,
      onSurfaceVariant: AppColors.mutedText,
      surfaceContainer: AppColors.navy,
      surfaceContainerHigh: AppColors.dreamPurple,
    ),
  );

  // Darker shades of the brand colours, so they can be read on white.
  static ThemeData get light => _build(
    const ColorScheme.light(
      primary: Color(0xFF00705F),
      onPrimary: Colors.white,
      secondary: Color(0xFF855B00),
      onSecondary: Colors.white,
      error: Color(0xFFB71C1C),
      onError: Colors.white,
      surface: Color(0xFFF7F8FD),
      onSurface: AppColors.midnight,
      onSurfaceVariant: Color(0xFF515A7D),
      surfaceContainer: Color(0xFFE9EBF7),
      surfaceContainerHigh: Color(0xFFDFE2F4),
    ),
  );

  static ThemeData _build(ColorScheme colors) {
    // Headings use weight 600; body text keeps the default 400-500.
    const heading = TextStyle(
      fontFamily: 'Poppins',
      fontWeight: FontWeight.w600,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      // See-through, so the DreamBackground behind each screen shows.
      scaffoldBackgroundColor: Colors.transparent,
      fontFamily: 'Poppins', // bundled in assets/fonts (see pubspec.yaml)
      textTheme: const TextTheme(titleLarge: heading), // page headings
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surfaceContainer,
        foregroundColor: colors.onSurface,
        titleTextStyle: heading.copyWith(fontSize: 20, color: colors.onSurface),
      ),
      cardTheme: CardThemeData(color: colors.surfaceContainer),
      drawerTheme: DrawerThemeData(backgroundColor: colors.surfaceContainer),
      // Thin, faded line (used under the Drawer header).
      dividerTheme: DividerThemeData(
        color: colors.onSurfaceVariant.withValues(alpha: 0.25),
        thickness: 0.5,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: colors.surfaceContainer,
        selectedItemColor: colors.primary,
        unselectedItemColor: colors.onSurfaceVariant,
        // Heavier and a little larger than the default, to be easier to read.
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
    );
  }
}
