import 'package:flutter/material.dart';

/// Brand colours, kept in one place so no screen hard-codes a hex value.
class AppColors {
  static const midnight = Color(0xFF0B1026); // app background
  static const navy = Color(0xFF141B3D); // cards, bars, drawer
  static const dreamPurple = Color(0xFF1A1240); // elevated surfaces
  static const neonTeal = Color(0xFF2DE2C4); // primary, buy/up
  static const profitGold = Color(0xFFF5C451); // accent
  static const lossCoral = Color(0xFFFF6B6B); // sell/down
  static const lightText = Color(0xFFEEF0FF);
  static const mutedText = Color(0xFF9AA3C7);
}

/// The app's Material 3 theme. Widgets read their colours and font from here.
class AppTheme {
  static ThemeData get dark {
    const colors = ColorScheme.dark(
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
    );

    // Headings use weight 600; body text keeps the default 400-500.
    const heading = TextStyle(
      fontFamily: 'Poppins',
      fontWeight: FontWeight.w600,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: AppColors.midnight,
      fontFamily: 'Poppins', // bundled in assets/fonts (see pubspec.yaml)
      textTheme: const TextTheme(titleLarge: heading), // page headings
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.lightText,
        titleTextStyle: heading.copyWith(
          fontSize: 20,
          color: AppColors.lightText,
        ),
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: AppColors.navy),
      // Thin, faded line (used under the Drawer header).
      dividerTheme: DividerThemeData(
        color: AppColors.mutedText.withValues(alpha: 0.25),
        thickness: 0.5,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.navy,
        selectedItemColor: AppColors.neonTeal,
        unselectedItemColor: AppColors.mutedText,
        // Heavier and a little larger than the default, to be easier to read.
        unselectedLabelStyle: TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
    );
  }
}
