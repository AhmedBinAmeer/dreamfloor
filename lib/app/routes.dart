import 'package:flutter/material.dart';

import '../views/screens/home_screen.dart';
import '../views/screens/kick_screen.dart';
import '../views/screens/settings_screen.dart';
import '../views/screens/splash_screen.dart';
import '../views/screens/totem_screen.dart';

/// Every named route in the app. Screens call
/// Navigator.pushNamed(context, AppRoutes.totem) instead of building pages.
class AppRoutes {
  static const splash = '/';
  static const home = '/home';
  static const totem = '/totem';
  static const kick = '/kick';
  static const settings = '/settings';

  // Maps each route name to the function that builds its screen.
  static Map<String, WidgetBuilder> get routes => {
    splash: (context) => const SplashScreen(),
    home: (context) => const HomeScreen(),
    totem: (context) => const TotemScreen(),
    kick: (context) => const KickScreen(),
    settings: (context) => const SettingsScreen(),
  };
}
