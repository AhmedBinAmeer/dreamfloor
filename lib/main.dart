import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/routes.dart';
import 'app/theme.dart';
import 'firebase_options.dart';
import 'repositories/account_repository.dart';
import 'repositories/backtest_repository.dart';
import 'repositories/market_repository.dart';
import 'repositories/trading_repository.dart';
import 'services/api_client.dart';
import 'services/connectivity_service.dart';
import 'services/database_helper.dart';
import 'services/firebase_service.dart';
import 'services/price_socket.dart';
import 'viewmodels/architect_view_model.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/connectivity_view_model.dart';
import 'viewmodels/deeper_level_view_model.dart';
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

  var firebaseReady = true;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // The app still starts, and the login screen says what is wrong.
    firebaseReady = false;
    debugPrint('Firebase did not start: $e');
  }
  final account = AccountRepository(
    FirebaseService(isReady: firebaseReady),
    database,
  );

  runApp(
    DreamfloorApp(
      marketRepository: MarketRepository(ApiClient.instance, database),
      connectivityService: ConnectivityService(),
      accountRepository: account,
      tradingRepository: TradingRepository(database, cloud: account),
      backtestRepository: BacktestRepository(
        ApiClient.instance,
        database,
        cloud: account,
      ),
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
    required this.backtestRepository,
    required this.accountRepository,
    this.backtestRunner,
  });

  // Passed in so tests can use fake ones instead of the internet.
  final MarketRepository marketRepository;
  final ConnectivityService connectivityService;
  final TradingRepository tradingRepository;
  final PriceSocket priceSocket;
  final BacktestRepository backtestRepository;
  final AccountRepository accountRepository;
  final BacktestRunner? backtestRunner; // null means use an isolate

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
        ChangeNotifierProvider(
          create: (context) => ArchitectViewModel(backtestRepository)..load(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              DeeperLevelViewModel(backtestRepository, runner: backtestRunner),
        ),
        // Comes after the two view models it reloads at login.
        ChangeNotifierProvider(
          create: (context) {
            final trading = context.read<TradingViewModel>();
            final architect = context.read<ArchitectViewModel>();
            return AuthViewModel(
              accountRepository,
              restoreData: (restore) async {
                await trading.replaceData(restore);
                await architect.load();
              },
            )..start();
          },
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
