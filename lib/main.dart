import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/routes.dart';
import 'app/theme.dart';
import 'firebase_options.dart';
import 'repositories/account_repository.dart';
import 'repositories/alert_repository.dart';
import 'repositories/backtest_repository.dart';
import 'repositories/favourites_repository.dart';
import 'repositories/lock_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/market_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/trading_repository.dart';
import 'services/api_client.dart';
import 'services/avatar_picker.dart';
import 'services/biometric_service.dart';
import 'services/connectivity_service.dart';
import 'services/database_helper.dart';
import 'services/firebase_service.dart';
import 'services/haptics_service.dart';
import 'services/notification_service.dart';
import 'services/price_socket.dart';
import 'services/shake_detector.dart';
import 'services/share_service.dart';
import 'viewmodels/architect_view_model.dart';
import 'viewmodels/alert_view_model.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/connectivity_view_model.dart';
import 'viewmodels/deeper_level_view_model.dart';
import 'viewmodels/favourites_view_model.dart';
import 'viewmodels/live_price_view_model.dart';
import 'viewmodels/lock_view_model.dart';
import 'viewmodels/settings_view_model.dart';
import 'viewmodels/trading_view_model.dart';
import 'viewmodels/watchlist_view_model.dart';
import 'views/widgets/lifecycle_watcher.dart';
import 'views/widgets/lock_screen.dart';

Future<void> main() async {
  // Needed before using plugins (such as sqflite) ahead of runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Opening the database creates the tables and wallet on first launch.
  final database = DatabaseHelper.instance;
  await database.database;

  // Read before the first frame, so the right theme shows from the start.
  final preferences = await SharedPreferences.getInstance();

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
  final firebase = FirebaseService(isReady: firebaseReady);
  final account = AccountRepository(firebase, database);

  runApp(
    DreamfloorApp(
      marketRepository: MarketRepository(ApiClient.instance, database),
      connectivityService: ConnectivityService(),
      accountRepository: account,
      lockRepository: LockRepository(preferences),
      biometricService: BiometricService(),
      profileRepository: ProfileRepository(firebase),
      avatarPicker: AvatarPicker(),
      tradingRepository: TradingRepository(database, cloud: account),
      backtestRepository: BacktestRepository(
        ApiClient.instance,
        database,
        cloud: account,
      ),
      priceSocket: PriceSocket(MarketRepository.watchlist),
      alertRepository: AlertRepository(database, cloud: account),
      favouritesRepository: FavouritesRepository(database),
      notificationService: NotificationService(),
      shakeDetector: ShakeDetector(),
      shareService: ShareService(),
      settingsRepository: SettingsRepository(preferences),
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
    required this.lockRepository,
    required this.biometricService,
    required this.profileRepository,
    required this.avatarPicker,
    required this.alertRepository,
    required this.favouritesRepository,
    required this.notificationService,
    required this.shakeDetector,
    required this.shareService,
    required this.settingsRepository,
    this.backtestRunner,
  });

  // Passed in so tests can use fake ones instead of the internet.
  final MarketRepository marketRepository;
  final ConnectivityService connectivityService;
  final TradingRepository tradingRepository;
  final PriceSocket priceSocket;
  final BacktestRepository backtestRepository;
  final AccountRepository accountRepository;
  final LockRepository lockRepository;
  final BiometricService biometricService;
  final ProfileRepository profileRepository;
  final AvatarPicker avatarPicker;
  final AlertRepository alertRepository;
  final FavouritesRepository favouritesRepository;
  final NotificationService notificationService;
  final ShakeDetector shakeDetector;
  final ShareService shareService;
  final SettingsRepository settingsRepository;
  final BacktestRunner? backtestRunner; // null means use an isolate

  @override
  Widget build(BuildContext context) {
    // Providers sit above MaterialApp so every screen can reach them.
    return MultiProvider(
      providers: [
        Provider<MarketRepository>.value(value: marketRepository),
        Provider<ShakeDetector>.value(value: shakeDetector),
        Provider<ShareService>.value(value: shareService),
        Provider<ProfileRepository>.value(value: profileRepository),
        Provider<AvatarPicker>.value(value: avatarPicker),
        ChangeNotifierProvider(
          create: (context) => SettingsViewModel(settingsRepository),
        ),
        ChangeNotifierProvider(
          create: (context) => ConnectivityViewModel(connectivityService),
        ),
        ChangeNotifierProvider(
          create: (context) => TradingViewModel(tradingRepository)..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => ArchitectViewModel(backtestRepository)..load(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              DeeperLevelViewModel(backtestRepository, runner: backtestRunner),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              AlertViewModel(alertRepository, notificationService)..load(),
        ),
        ChangeNotifierProvider(
          create: (context) =>
              FavouritesViewModel(favouritesRepository)..load(),
        ),
        // Comes after the view models it reloads at login.
        ChangeNotifierProvider(
          create: (context) {
            final trading = context.read<TradingViewModel>();
            final architect = context.read<ArchitectViewModel>();
            final alerts = context.read<AlertViewModel>();
            final favourites = context.read<FavouritesViewModel>();
            return AuthViewModel(
              accountRepository,
              restoreData: (restore) async {
                await trading.replaceData(restore);
                await architect.load();
                await alerts.load();
                await favourites.load();
              },
            )..start();
          },
        ),
        ChangeNotifierProvider(
          create: (context) => LockViewModel(
            lockRepository,
            biometricService,
            context.read<AuthViewModel>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (context) => LivePriceViewModel(
            priceSocket,
            marketRepository,
            connectivityService,
            onPrices: (prices) async {
              final settings = context.read<SettingsViewModel>();
              final auth = context.read<AuthViewModel>();
              final alerts = context.read<AlertViewModel>();
              final trading = context.read<TradingViewModel>();
              // Nobody's notifications may appear on the login screen.
              if (auth.isSignedIn) {
                alerts.checkPrices(prices, notify: settings.priceAlerts).then((
                  fired,
                ) {
                  if (fired && settings.priceAlerts) {
                    HapticsService.alertFired();
                  }
                });
              }
              final filled = await trading.checkPendingOrders(prices);
              if (auth.isSignedIn && filled.isNotEmpty) {
                HapticsService.orderFilled();
              }
              if (auth.isSignedIn && settings.orderFills) {
                filled.forEach(alerts.notifyFill);
              }
            },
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
        // Consumer rebuilds MaterialApp when the theme setting changes.
        child: Consumer<SettingsViewModel>(
          builder: (context, settings, _) => MaterialApp(
            title: 'Dreamfloor',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            initialRoute: AppRoutes.splash, // the first screen shown
            routes: AppRoutes.routes,
            // Drawn above every route, so the lock covers dialogs too.
            builder: (context, child) {
              final locked = context.watch<LockViewModel>().isLocked;
              return Stack(
                children: [
                  // Screen readers must not read what is behind the lock.
                  ExcludeSemantics(excluding: locked, child: child),
                  if (locked) const LockScreen(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
