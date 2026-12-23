import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;

import 'design_tokens.dart';
import 'transitions.dart';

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

    final dark = colors.brightness == Brightness.dark;
    // Glass without blur: white at a low (dark) or high (light) opacity, so
    // the animated background shows through cards, panels and text boxes.
    final glass = Colors.white.withValues(
      alpha: dark ? GlassStyle.cardDarkFill : GlassStyle.cardLightFill,
    );
    final edge = BorderSide(
      color: (dark ? Colors.white : colors.onSurface).withValues(
        alpha: GlassStyle.cardEdge,
      ),
    );
    final popup = colors.surfaceContainer.withValues(
      alpha: GlassStyle.popupFill,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      // See-through, so the DreamBackground behind each screen shows.
      scaffoldBackgroundColor: Colors.transparent,
      fontFamily: 'Poppins', // bundled in assets/fonts (see pubspec.yaml)
      textTheme: const TextTheme(titleLarge: heading), // page headings
      // Every forward navigation slides and fades (see transitions.dart).
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SharedAxisTransitionsBuilder(),
          TargetPlatform.iOS: SharedAxisTransitionsBuilder(),
        },
      ),
      // See-through bars: the background flows behind the title.
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        // A see-through bar cannot tell Android which status bar icons to
        // use, so say it: light icons on dark, dark icons on light.
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        foregroundColor: colors.onSurface,
        titleTextStyle: heading.copyWith(fontSize: 20, color: colors.onSurface),
      ),
      cardColor: glass, // also used by ExpansionPanel (Totem)
      cardTheme: CardThemeData(
        color: glass,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.md),
          side: edge,
        ),
      ),
      // Dialogs and sheets sit over a dimmed app, so they are nearly solid.
      dialogTheme: DialogThemeData(
        backgroundColor: popup,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: edge,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: popup,
        modalBackgroundColor: popup,
        elevation: 0,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(Radii.lg),
          ),
          side: edge,
        ),
      ),
      // Rounded, frosted text boxes.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(
          alpha: dark ? GlassStyle.fieldDarkFill : GlassStyle.fieldLightFill,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
          borderSide: edge,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
          borderSide: edge,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
      ),
      tabBarTheme: const TabBarThemeData(dividerColor: Colors.transparent),
      chipTheme: ChipThemeData(
        backgroundColor: glass,
        side: edge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
      ),
      // The menu is glass: the darkened, blurred app shows through it.
      drawerTheme: DrawerThemeData(
        backgroundColor: colors.surfaceContainer,
        scrimColor: AppColors.midnight.withValues(alpha: GlassStyle.scrim),
      ),
      // Thin, faded line (used under the Drawer header).
      dividerTheme: DividerThemeData(
        color: colors.onSurfaceVariant.withValues(alpha: 0.25),
        thickness: 0.5,
      ),
      // Sits inside the floating glass bar (see home_screen.dart).
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // The same size selected or not, so every label stays on one line
        // (the selected icon is scaled up by a transform, in home_screen.dart).
        selectedIconTheme: const IconThemeData(size: 24),
        unselectedIconTheme: const IconThemeData(size: 24),
        selectedItemColor: colors.primary,
        unselectedItemColor: colors.onSurfaceVariant,
        // Heavier and a little larger than the default, to be easier to read.
        // The same size selected or not, so "Reality Check" fits.
        // Not bolder when selected: bold "Reality Check" would not fit the
        // pill. The colour and the pill show which tab is selected.
        selectedLabelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w500,
          fontSize: 11.5,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Poppins',
          fontWeight: FontWeight.w500,
          fontSize: 11.5,
        ),
      ),
    );
  }
}
