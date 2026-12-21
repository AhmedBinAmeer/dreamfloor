import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/price_detail_view_model.dart';
import '../viewmodels/trading_view_model.dart';
import '../views/screens/home_screen.dart';
import '../views/screens/kick_screen.dart';
import '../views/screens/price_detail_screen.dart';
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
  static const priceDetail = '/price'; // argument: the symbol (String)

  // Maps each route name to the function that builds its screen.
  static Map<String, WidgetBuilder> get routes => {
    splash: (context) => const SplashScreen(),
    home: (context) => const HomeScreen(),
    totem: (context) => const TotemScreen(),
    kick: (context) => const KickScreen(),
    settings: (context) => const SettingsScreen(),
    priceDetail: (context) {
      // Read the argument that was passed to pushNamed.
      final symbol = ModalRoute.of(context)!.settings.arguments as String;
      // A new ViewModel each time; provider disposes it when we go back.
      return ChangeNotifierProvider(
        create: (context) => PriceDetailViewModel(
          context.read(),
          symbol,
          onFreshPrices: context.read<TradingViewModel>().checkPendingOrders,
        )..load(),
        child: const PriceDetailScreen(),
      );
    },
  };
}
