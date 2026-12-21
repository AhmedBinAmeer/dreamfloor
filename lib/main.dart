import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/routes.dart';
import 'app/theme.dart';
import 'repositories/market_repository.dart';
import 'repositories/trading_repository.dart';
import 'services/api_client.dart';
import 'services/connectivity_service.dart';
import 'services/database_helper.dart';
import 'services/price_socket.dart';
import 'viewmodels/connectivity_view_model.dart';
import 'viewmodels/live_price_view_model.dart';
import 'viewmodels/trading_view_model.dart';
import 'viewmodels/watchlist_view_model.dart';
import 'views/widgets/lifecycle_watcher.dart';

Future<void> main() async {
  // Needed before using plugins (such as sqflite) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Opening the database creates the tables and wallet on first launch.
  final database = DatabaseHelper.instance;
  await database.database;

  runApp(
    DreamfloorApp(
      marketRepository: MarketRepository(ApiClient.instance, database),
      connectivityService: ConnectivityService(),
      tradingRepository: TradingRepository(database),
      priceSocket: PriceSocket(MarketRepository.watchlist),
    ),
  );
}

/// Root widget: sets up the theme and the named routes once for the whole app.
class DreamfloorApp extends StatelessWidget {
  const DreamfloorApp({
    super.key,
    required this.marketRepository,
    required this.connectivityService,
    required this.tradingRepository,
    required this.priceSocket,
  });

  // Passed in so tests can use fake ones instead of the internet.
  final MarketRepository marketRepository;
  final ConnectivityService connectivityService;
  final TradingRepository tradingRepository;
  final PriceSocket priceSocket;

  @override
  Widget build(BuildContext context) {
    // Providers sit above MaterialApp so every screen can reach them.
    return MultiProvider(
      providers: [
        Provider<MarketRepository>.value(value: marketRepository),
        ChangeNotifierProvider(
          create: (context) => ConnectivityViewModel(connectivityService),
        ),
        ChangeNotifierProvider(
          create: (context) => TradingViewModel(tradingRepository)..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => LivePriceViewModel(
            priceSocket,
            marketRepository,
            connectivityService,
            onPrices: context.read<TradingViewModel>().checkPendingOrders,
          ),
        ),
        // Created on first use and kept, so switching tabs does not refetch.
        ChangeNotifierProvider(
          create: (context) => WatchlistViewModel(
            context.read(),
            onFetched: context.read<LivePriceViewModel>().addFetched,
          )..load(),
        ),
      ],
      // Closes the price socket while the app is in the background.
      child: LifecycleWatcher(
        child: MaterialApp(
          title: 'Dreamfloor',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark,
          initialRoute: AppRoutes.splash, // the first screen shown
          routes: AppRoutes.routes,
        ),
      ),
    );
  }
}
