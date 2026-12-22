import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../models/portfolio_summary.dart';
import '../repositories/alert_repository.dart';
import '../repositories/home_widget_repository.dart';
import '../repositories/market_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/trading_repository.dart';
import '../services/api_client.dart';
import '../services/battery_service.dart';
import '../services/database_helper.dart';
import '../services/home_widget_service.dart';
import '../services/notification_service.dart';
import '../viewmodels/alert_view_model.dart';

/// Where Android starts the app's code in the background. It runs in its own
/// isolate, with no screens and none of the objects made in main().
@pragma('vm:entry-point') // stops the release build from removing it
void backgroundDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized(); // makes plugins usable here
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.reload();
      final database = DatabaseHelper.instance;
      await runBackgroundCheck(
        settings: SettingsRepository(preferences),
        batterySaver: await BatteryService().isSaveMode(),
        market: MarketRepository(ApiClient.instance, database),
        alerts: AlertViewModel(
          AlertRepository(database),
          NotificationService(),
        ),
        trading: TradingRepository(database),
        widget: HomeWidgetRepository(HomeWidgetService()),
        now: DateTime.now(),
      );
      return true;
    } catch (e) {
      debugPrint('Background check failed: $e');
      return false; // WorkManager will try again later
    }
  });
}

/// Fires any price alert that has been reached and refreshes the widget.
/// Kept apart from the dispatcher so that it can be tested.
Future<void> runBackgroundCheck({
  required SettingsRepository settings,
  required bool batterySaver,
  required MarketRepository market,
  required AlertViewModel alerts,
  required TradingRepository trading,
  required HomeWidgetRepository widget,
  required DateTime now,
}) async {
  // Nothing for a logged-out phone, and nothing while saving battery.
  if (!settings.signedIn || batterySaver) return;

  await alerts.load();
  final positions = await trading.loadPositions();
  final symbols = {
    if (settings.priceAlerts)
      for (final alert in alerts.alerts)
        if (alert.isActive) alert.symbol,
    ...positions.keys,
  };

  final prices = <String, double>{};
  for (final symbol in symbols) {
    try {
      prices[symbol] = (await market.fetchTicker(symbol)).price;
    } on ApiException {
      // Try the other coins; this one is checked next time.
    }
  }

  // With the setting off the alerts are left waiting, not used up.
  if (settings.priceAlerts) {
    await alerts.checkPrices(prices, askPermission: false);
  }
  if (positions.keys.every(prices.containsKey)) {
    await widget.save(
      PortfolioSummary(
        await trading.loadWallet(),
        positions.values.toList(),
        prices,
      ),
      now,
    );
  }
}
