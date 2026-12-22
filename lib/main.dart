import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/background_task.dart';
import 'app/routes.dart';
import 'engine/optimiser.dart';
import 'app/theme.dart';
import 'engine/trading_engine.dart' show TargetKind;
import 'firebase_options.dart';
import 'models/progress.dart';
import 'repositories/account_repository.dart';
import 'repositories/alert_repository.dart';
import 'repositories/backtest_repository.dart';
import 'repositories/favourites_repository.dart';
import 'repositories/home_widget_repository.dart';
import 'repositories/journal_repository.dart';
import 'repositories/leaderboard_repository.dart';
import 'repositories/lock_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/progress_repository.dart';
import 'repositories/market_repository.dart';
import 'repositories/settings_repository.dart';
import 'repositories/trading_repository.dart';
import 'services/api_client.dart';
import 'services/avatar_picker.dart';
import 'services/background_scheduler.dart';
import 'services/battery_service.dart';
import 'services/biometric_service.dart';
import 'services/connectivity_service.dart';
import 'services/crash_service.dart';
import 'services/database_helper.dart';
import 'services/exchange_rate_service.dart';
import 'services/firebase_service.dart';
import 'services/haptics_service.dart';
import 'services/home_widget_service.dart';
import 'services/notification_service.dart';
import 'services/price_socket.dart';
import 'services/shake_detector.dart';
import 'services/share_service.dart';
import 'services/speech_service.dart';
import 'viewmodels/architect_view_model.dart';
import 'viewmodels/alert_view_model.dart';
import 'viewmodels/auth_view_model.dart';
import 'viewmodels/battery_view_model.dart';
import 'viewmodels/home_widget_view_model.dart';
import 'viewmodels/connectivity_view_model.dart';
import 'viewmodels/deeper_level_view_model.dart';
import 'viewmodels/optimiser_view_model.dart';
import 'viewmodels/progress_view_model.dart';
import 'viewmodels/favourites_view_model.dart';
import 'viewmodels/journal_view_model.dart';
import 'viewmodels/leaderboard_view_model.dart';
import 'viewmodels/live_price_view_model.dart';
import 'viewmodels/lock_view_model.dart';
import 'viewmodels/settings_view_model.dart';
import 'viewmodels/trading_view_model.dart';
import 'viewmodels/watchlist_view_model.dart';
import 'views/screens/scan_screen.dart';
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
    CrashService.start();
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
      journalRepository: JournalRepository(database),
      progressRepository: ProgressRepository(database, cloud: account),
      leaderboardRepository: LeaderboardRepository(firebase),
      exchangeRates: ExchangeRateService(),
      homeWidgetRepository: HomeWidgetRepository(HomeWidgetService()),
      backgroundScheduler: BackgroundScheduler(backgroundDispatcher),
      batteryService: BatteryService(),
      speechService: SpeechService(),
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
    required this.journalRepository,
    required this.progressRepository,
    required this.leaderboardRepository,
    this.scannerBuilder = cameraScanner,
    this.exchangeRates,
    this.backtestRunner,
    this.optimiserRunner,
    this.homeWidgetRepository,
    this.backgroundScheduler,
    this.batteryService,
    this.speechService,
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
  final JournalRepository journalRepository;
  final ProgressRepository progressRepository;
  final LeaderboardRepository leaderboardRepository;
  final ScannerBuilder scannerBuilder; // the camera
  final ExchangeRateService? exchangeRates;
  final BacktestRunner? backtestRunner; // null means use an isolate
  final OptimiserRunner? optimiserRunner; // the same
  // Phone features that are left out (null) in most tests.
  final HomeWidgetRepository? homeWidgetRepository;
  final BackgroundScheduler? backgroundScheduler;
  final BatteryService? batteryService;
  final SpeechService? speechService;

  /// Keeps the live stream following every coin the user cares about, not
  /// only the five default ones.
  LivePriceViewModel _trackingCoins(
    BuildContext context,
    LivePriceViewModel live,
  ) {
    final trading = context.read<TradingViewModel>();
    final favourites = context.read<FavouritesViewModel>();
    final alerts = context.read<AlertViewModel>();
    void track() => live.track({
      for (final p in trading.positions) p.symbol,
      for (final o in trading.pendingOrders) o.symbol,
      for (final a in alerts.alerts) a.symbol,
      ...favourites.symbols,
    });
    for (final source in [trading, favourites, alerts]) {
      source.addListener(track);
    }
    track();
    return live;
  }

  /// Redraws prices less often while the battery is low.
  LivePriceViewModel _savingBattery(
    BuildContext context,
    LivePriceViewModel live,
  ) {
    final battery = context.read<BatteryViewModel>();
    void apply() => live.slowUpdates = battery.isSaving;
    battery.addListener(apply);
    apply();
    return live;
  }

  @override
  Widget build(BuildContext context) {
    // Providers sit above MaterialApp so every screen can reach them.
    return MultiProvider(
      providers: [
        Provider<MarketRepository>.value(value: marketRepository),
        Provider<ShakeDetector>.value(value: shakeDetector),
        Provider<ShareService>.value(value: shareService),
        Provider<BacktestRepository>.value(value: backtestRepository),
        Provider<SpeechService?>.value(value: speechService),
        Provider<ScannerBuilder>.value(value: scannerBuilder),
        ChangeNotifierProvider(
          create: (context) => BatteryViewModel(batteryService),
        ),
        ChangeNotifierProvider(
          create: (context) => ProgressViewModel(progressRepository)..load(),
        ),
        Provider<OptimiserRunner>.value(
          value: optimiserRunner ?? searchInIsolate,
        ),
        Provider<ProfileRepository>.value(value: profileRepository),
        Provider<AvatarPicker>.value(value: avatarPicker),
        ChangeNotifierProvider(
          create: (context) =>
              SettingsViewModel(settingsRepository, exchangeRates),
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
        ChangeNotifierProvider(
          create: (context) => JournalViewModel(journalRepository)..load(),
        ),
        // Comes after the view models it reloads at login.
        ChangeNotifierProvider(
          create: (context) {
            final trading = context.read<TradingViewModel>();
            final architect = context.read<ArchitectViewModel>();
            final alerts = context.read<AlertViewModel>();
            final favourites = context.read<FavouritesViewModel>();
            final journal = context.read<JournalViewModel>();
            final progress = context.read<ProgressViewModel>();
            return AuthViewModel(
              accountRepository,
              restoreData: (restore) async {
                await trading.replaceData(restore);
                await architect.load();
                await alerts.load();
                await favourites.load();
                await journal.load();
                await progress.load();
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
          create: (context) => _savingBattery(
            context,
            _trackingCoins(
              context,
              LivePriceViewModel(
                priceSocket,
                marketRepository,
                connectivityService,
                onPrices: (prices) async {
                  final settings = context.read<SettingsViewModel>();
                  final auth = context.read<AuthViewModel>();
                  final alerts = context.read<AlertViewModel>();
                  final trading = context.read<TradingViewModel>();
                  final progress = context.read<ProgressViewModel>();
                  // Nobody's notifications may appear on the login screen.
                  if (auth.isSignedIn) {
                    alerts
                        .checkPrices(prices, notify: settings.priceAlerts)
                        .then((fired) {
                          if (fired && settings.priceAlerts) {
                            HapticsService.alertFired();
                          }
                        });
                  }
                  final sold = await trading.checkTargets(prices);
                  if (auth.isSignedIn && sold.isNotEmpty) {
                    HapticsService.orderFilled();
                  }
                  if (auth.isSignedIn && settings.orderFills) {
                    for (final (:order, :kind) in sold) {
                      alerts.notifyFill(
                        order,
                        title: kind == TargetKind.stopLoss
                            ? 'Stop-loss sold'
                            : 'Take-profit sold',
                      );
                    }
                  }
                  final filled = await trading.checkPendingOrders(prices);
                  if (auth.isSignedIn && filled.isNotEmpty) {
                    HapticsService.orderFilled();
                  }
                  if (auth.isSignedIn && settings.orderFills) {
                    filled.forEach(alerts.notifyFill);
                  }
                  // Waiting orders and targets are trades too (XP).
                  if (auth.isSignedIn) {
                    for (var i = 0; i < sold.length + filled.length; i++) {
                      await progress.record(ActivityType.trade);
                    }
                  }
                },
              ),
            ),
          ),
        ),
        // Not lazy: it keeps the user's line current in the background.
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => LeaderboardViewModel(
            leaderboardRepository,
            context.read(),
            context.read(),
            context.read(),
          ),
        ),
        // Not lazy: nothing on screen asks for it.
        if (homeWidgetRepository != null)
          Provider<HomeWidgetViewModel>(
            lazy: false,
            create: (context) => HomeWidgetViewModel(
              homeWidgetRepository!,
              backgroundScheduler,
              context.read(),
              context.read(),
              context.read(),
              saveSignedIn: settingsRepository.saveSignedIn,
            ),
            dispose: (context, viewModel) => viewModel.dispose(),
          ),
        // Created on first use and kept, so switching tabs does not refetch.
        ChangeNotifierProvider(
          create: (context) {
            final watchlist = WatchlistViewModel(
              context.read(),
              onFetched: context.read<LivePriceViewModel>().addFetched,
            )..load();
            // Favourites found with the search join the list.
            final favourites = context.read<FavouritesViewModel>();
            favourites.addListener(
              () => watchlist.setFavourites(favourites.symbols),
            );
            watchlist.setFavourites(favourites.symbols);
            return watchlist;
          },
        ),
      ],
      // Closes the price socket while the app is in the background.
      child: LifecycleWatcher(
        // Consumer rebuilds MaterialApp when the theme setting changes.
        child: Consumer<SettingsViewModel>(
          builder: (context, settings, _) => MaterialApp(
            title: 'Dreamfloor',
            // Urdu is written right to left; these delegates make every
            // screen mirror itself and translate Flutter's own widgets.
            locale: settings.locale,
            supportedLocales: const [Locale('en'), Locale('ur')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            initialRoute: AppRoutes.splash, // the first screen shown
            routes: AppRoutes.routes,
            onGenerateRoute: AppRoutes.onGenerateRoute,
            // Drawn above every route, so the lock covers dialogs too.
            builder: (context, child) {
              final locked = context.watch<LockViewModel>().isLocked;
              final saving = context.watch<BatteryViewModel>().isSaving;
              final media = MediaQuery.of(context);
              return MediaQuery(
                // Widgets that animate check this flag.
                data: media.copyWith(
                  disableAnimations: media.disableAnimations || saving,
                ),
                child: Stack(
                  children: [
                    // Screen readers must not read what is behind the lock.
                    ExcludeSemantics(excluding: locked, child: child),
                    if (locked) const LockScreen(),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
