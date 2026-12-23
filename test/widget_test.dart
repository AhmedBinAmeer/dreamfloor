import 'package:dreamfloor/app/routes.dart';
import 'package:dreamfloor/engine/backtest_engine.dart';
import 'package:dreamfloor/engine/optimiser.dart';
import 'package:dreamfloor/main.dart';
import 'package:dreamfloor/models/alert.dart';
import 'package:dreamfloor/models/app_user.dart';
import 'package:dreamfloor/models/journal_entry.dart';
import 'package:dreamfloor/models/lesson.dart';
import 'package:dreamfloor/models/order.dart';
import 'package:dreamfloor/models/position.dart';
import 'package:dreamfloor/models/strategy_config.dart';
import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/models/wallet.dart';
import 'package:dreamfloor/views/screens/price_detail_screen.dart';
import 'package:dreamfloor/views/widgets/price_chart.dart';
import 'package:dreamfloor/views/widgets/sparkline.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:dreamfloor/viewmodels/leaderboard_view_model.dart';
import 'package:dreamfloor/views/widgets/xp_ring.dart';
import 'package:dreamfloor/views/widgets/allocation_donut.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'fake_market_repository.dart';

/// Moves the fake clock past the splash screen. Tests never draw real frames,
/// so the splash first hits its 5 s timeout and then waits its 2 s.
Future<void> finishSplash(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

/// The phone features of Milestone 8, faked, so a test can inspect them.
class Fakes {
  final alerts = FakeAlertRepository();
  final favourites = FakeFavouritesRepository();
  final notifications = FakeNotificationService();
  final shake = FakeShakeDetector();
  final share = FakeShareService();
  final settings = FakeSettingsRepository();
  final trading = FakeTradingRepository();
  final lock = FakeLockRepository();
  final biometrics = FakeBiometricService();
  final profile = FakeProfileRepository();
  final journal = FakeJournalRepository();
  final rates = FakeExchangeRateService();
  final progress = FakeProgressRepository();
  final homeWidget = FakeHomeWidgetRepository();
  final battery = FakeBatteryService();
  final leaderboard = FakeLeaderboardRepository();
  String scannedCode = ''; // what the pretend camera sees
}

/// The app with made-up prices, so tests never use the internet.
Widget app([
  FakeMarketRepository? repository,
  FakeConnectivityService? connectivity,
  FakeSocketServer? server,
  FakeBacktestRepository? backtests,
  FakeAccountRepository? account,
  Fakes? fakes,
]) => DreamfloorApp(
  alertRepository: (fakes ??= Fakes()).alerts,
  favouritesRepository: fakes.favourites,
  notificationService: fakes.notifications,
  shakeDetector: fakes.shake,
  shareService: fakes.share,
  settingsRepository: fakes.settings,
  accountRepository: account ?? FakeAccountRepository(),
  backtestRepository: backtests ?? FakeBacktestRepository(),
  // Isolates do not finish under the test clock, so run it directly.
  backtestRunner: (request) async => runBacktest(request),
  optimiserRunner: (request) => Stream.fromIterable(search(request)),
  priceSocket: (server ?? FakeSocketServer()).socket(),
  marketRepository: repository ?? FakeMarketRepository(),
  connectivityService: connectivity ?? FakeConnectivityService(),
  tradingRepository: fakes.trading,
  lockRepository: fakes.lock,
  biometricService: fakes.biometrics,
  profileRepository: fakes.profile,
  avatarPicker: FakeAvatarPicker(),
  journalRepository: fakes.journal,
  exchangeRates: fakes.rates,
  progressRepository: fakes.progress,
  homeWidgetRepository: fakes.homeWidget,
  batteryService: fakes.battery,
  leaderboardRepository: fakes.leaderboard,
  // A button instead of the camera.
  scannerBuilder: (onCode) => Center(
    child: TextButton(
      onPressed: () => onCode(fakes!.scannedCode),
      child: const Text('Pretend scan'),
    ),
  ),
);

/// Starts the app and waits for the splash screen to finish.
Future<void> openHome(WidgetTester tester) async {
  await tester.pumpWidget(app());
  await finishSplash(tester);
}

/// Opens a Drawer item from the home screen.
Future<void> openFromDrawer(WidgetTester tester, String name) async {
  await tester.tap(find.byTooltip('Open navigation menu'));
  await tester.pumpAndSettle();
  final item = find.widgetWithText(ListTile, name);
  // On a short screen the menu has to be scrolled.
  await tester.scrollUntilVisible(
    item,
    100,
    scrollable: find
        .descendant(of: find.byType(Drawer), matching: find.byType(Scrollable))
        .first,
  );
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

void main() {
  // The background and loader animate for ever, which pumpAndSettle would
  // wait on, so the app runs with reduce motion on.
  setUp(() {
    TestWidgetsFlutterBinding
        .instance
        .platformDispatcher
        .accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearAccessibilityFeaturesTestValue();
  });

  testWidgets('the guard asks for a login and then opens home', (tester) async {
    final account = FakeAccountRepository(signedIn: false);
    await tester.pumpWidget(app(null, null, null, null, account));
    await finishSplash(tester);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);

    // An empty form is stopped by the validators.
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('email')), 'ali@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'wrong-one');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong email or password.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('password')), 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });

  testWidgets('a saved session restarts the waiting uploads', (tester) async {
    final account = FakeAccountRepository();
    await tester.pumpWidget(app(null, null, null, null, account));
    await finishSplash(tester);
    expect(account.resumed, 1);
  });

  testWidgets('register checks that the passwords match', (tester) async {
    final account = FakeAccountRepository(signedIn: false);
    await tester.pumpWidget(app(null, null, null, null, account));
    await finishSplash(tester);
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);

    Future<void> submit(String confirm) async {
      await tester.enterText(find.byKey(const Key('confirm')), confirm);
      final button = find.widgetWithText(FilledButton, 'Create account');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byKey(const Key('name')), 'Sara');
    await tester.enterText(find.byKey(const Key('email')), 'sara@example.com');
    await tester.enterText(find.byKey(const Key('password')), 'secret1');
    await submit('secret2');
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(account.currentUser, isNull);

    await submit('secret1');
    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);

    await tester.tap(find.text("I've verified"));
    await tester.pumpAndSettle();
    expect(find.textContaining('Not verified yet'), findsOneWidget);

    account.linkClicked = true;
    await tester.tap(find.text("I've verified"));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    // Register was closed, so there is nothing to go back to.
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.canPop(), isFalse);
  });

  testWidgets('register can go back to login', (tester) async {
    await tester.pumpWidget(
      app(null, null, null, null, FakeAccountRepository(signedIn: false)),
    );
    await finishSplash(tester);
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('I already have an account'));
    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('a signed-in user skips login and register', (tester) async {
    await openHome(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    for (final route in [AppRoutes.login, AppRoutes.register]) {
      navigator.pushNamed(route);
      await tester.pumpAndSettle();
      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(navigator.canPop(), isFalse);
    }
  });

  testWidgets('Logout in the drawer asks, then shows login', (tester) async {
    await openHome(tester);
    Future<void> chooseLogout() async {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Logout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();
    }

    await chooseLogout();
    await tester.tap(find.text('Stay'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);

    await chooseLogout();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
  });

  testWidgets('signing out goes back to the login screen', (tester) async {
    await openHome(tester);
    await openFromDrawer(tester, 'Settings');
    expect(find.text('ali@example.com'), findsOneWidget);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);
  });

  testWidgets('splash shows the logo and then opens home', (tester) async {
    await tester.pumpWidget(app());
    final splashLogo = find.bySemanticsLabel('Dreamfloor logo');
    expect(splashLogo, findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsNothing);

    await finishSplash(tester);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(splashLogo, findsNothing); // splash was replaced
  });

  testWidgets('bottom bar switches between the four tabs', (tester) async {
    await openHome(tester);
    final tabs = {
      'The Dream': 'Virtual money only. Not financial advice.',
      'Deeper Level':
          'Create a strategy in The Architect first, then test it here.',
      'The Architect': 'No strategies yet. Design your first one.',
      'Reality Check': 'Total portfolio value',
    };
    final bar = find.byType(BottomNavigationBar);

    for (final tab in tabs.entries) {
      await tester.tap(find.descendant(of: bar, matching: find.text(tab.key)));
      await tester.pumpAndSettle();
      expect(find.text(tab.value), findsOneWidget);
    }
  });

  testWidgets('drawer opens each screen and back returns home', (tester) async {
    await openHome(tester);
    final items = {
      'Totem': 'What is a candle?',
      'The Kick': 'No alerts yet.',
      'Settings': 'Theme',
    };

    for (final item in items.entries) {
      await openFromDrawer(tester, item.key);
      expect(find.text(item.value), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(BottomNavigationBar), findsOneWidget);
    }
  });

  testWidgets('watchlist shows five coins and opens the detail', (
    tester,
  ) async {
    await openHome(tester);
    for (final name in ['BTC', 'ETH', 'BNB', 'SOL', 'XRP']) {
      expect(find.text(name), findsOneWidget);
    }

    await tester.tap(find.text('ETH'));
    await tester.pumpAndSettle();
    expect(find.byType(PriceDetailScreen), findsOneWidget);
    expect(find.text('ETH / USDT'), findsOneWidget);
    expect(find.text('24h high'), findsOneWidget);
  });

  testWidgets('a failed request shows a retry button that works', (
    tester,
  ) async {
    final repository = FakeMarketRepository()..fail = true;
    await tester.pumpWidget(app(repository));
    await finishSplash(tester);
    expect(find.text('No connection'), findsOneWidget);

    repository.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('BTC'), findsOneWidget);
  });

  testWidgets('the offline banner follows the network', (tester) async {
    final network = FakeConnectivityService();
    await tester.pumpWidget(app(null, network));
    await finishSplash(tester);
    final banner = find.text('Offline - showing cached data');
    expect(banner, findsNothing);

    network.change(false);
    await tester.pumpAndSettle();
    expect(banner, findsOneWidget);

    network.change(true);
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
  });

  testWidgets('offline shows the last saved prices', (tester) async {
    final repository = FakeMarketRepository()
      ..fail = true
      ..cached = const [
        Ticker(
          symbol: 'BTCUSDT',
          price: 42000,
          changePercent: 1,
          high: 43000,
          low: 41000,
          volume: 5,
        ),
      ];
    await tester.pumpWidget(
      app(repository, FakeConnectivityService(online: false)),
    );
    await finishSplash(tester);

    expect(find.text('42,000.00'), findsOneWidget);
    expect(find.text('Offline - showing cached data'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('a confirmed buy shows up as a position', (tester) async {
    await openHome(tester);
    expect(find.text('100,000.00 USDT'), findsOneWidget);

    await tester.tap(find.text('ETH')); // the fake price is 100
    await tester.pumpAndSettle();
    expect(
      find.text('Virtual money only. Not financial advice.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Buy'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('amount')), '1001');
    await tester.pumpAndSettle();
    expect(find.text('Quantity: 10 ETH'), findsOneWidget);
    expect(find.text('Fee (0.1%): 1.00 USDT'), findsOneWidget);

    await tester.ensureVisible(find.text('Review order'));
    await tester.tap(find.text('Review order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Bought 10 ETH'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('98,999.00 USDT'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('10 ETH'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('10 ETH'), findsOneWidget);
  });

  testWidgets('Buy and Sell are disabled while offline', (tester) async {
    await tester.pumpWidget(app(null, FakeConnectivityService(online: false)));
    await finishSplash(tester);
    await tester.tap(find.text('ETH'));
    await tester.pumpAndSettle();
    final buttons = tester.widgetList<FilledButton>(find.byType(FilledButton));
    expect(buttons.map((b) => b.onPressed), [null, null]);
  });

  testWidgets('a limit order waits as pending and can be cancelled', (
    tester,
  ) async {
    await openHome(tester);
    await tester.tap(find.text('ETH'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Buy'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Limit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('limit')), '50');
    await tester.enterText(find.byKey(const Key('amount')), '1001');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Review order'));
    await tester.tap(find.text('Review order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 20 coins at 50 plus the fee is held, but not yet spent.
    expect(find.text('100,000.00 USDT'), findsOneWidget);
    expect(find.text('1,001.00 held for pending orders'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Cancel'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Pending orders'), findsNothing);
  });

  testWidgets('the dialog says a met limit fills at the current price', (
    tester,
  ) async {
    await openHome(tester);
    await tester.tap(find.text('ETH')); // the fake price is 100
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Buy'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Limit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('limit')), '120');
    await tester.enterText(find.byKey(const Key('amount')), '1001');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Review order'));
    await tester.tap(find.text('Review order'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Limit already met: fills now at 100.00 USDT'),
      findsOneWidget,
    );
  });

  testWidgets('live prices update the watchlist and position P&L', (
    tester,
  ) async {
    final server = FakeSocketServer();
    await tester.pumpWidget(app(null, null, server));
    await finishSplash(tester);

    server.send('BTCUSDT', 123);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('123.00'), findsOneWidget);
  });

  testWidgets('a live price fills a pending order', (tester) async {
    final server = FakeSocketServer();
    await tester.pumpWidget(app(null, null, server));
    await finishSplash(tester);
    await tester.tap(find.text('ETH'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Buy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Limit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('limit')), '50');
    await tester.enterText(find.byKey(const Key('amount')), '1001');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Review order'));
    await tester.tap(find.text('Review order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    server.send('ETHUSDT', 49);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('98,999.00 USDT'), findsOneWidget);
    // Bought at 50, now 49: 20 coins lose 20 USDT.
    await tester.scrollUntilVisible(
      find.text('P&L -20.00 USDT'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pending orders'), findsNothing);

    server.send('ETHUSDT', 52);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('P&L +40.00 USDT'), findsOneWidget);
  });

  testWidgets('the socket closes in the background and reopens', (
    tester,
  ) async {
    final server = FakeSocketServer();
    await tester.pumpWidget(app(null, null, server));
    await finishSplash(tester);
    expect(server.opened, 1);

    void change(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    change(AppLifecycleState.inactive);
    expect(server.closed, 0); // a dialog does not stop the prices
    change(AppLifecycleState.hidden);
    change(AppLifecycleState.paused);
    expect(server.closed, 1);
    await tester.pump(const Duration(minutes: 1));
    expect(server.opened, 1); // no retries while in the background

    change(AppLifecycleState.hidden);
    change(AppLifecycleState.inactive);
    change(AppLifecycleState.resumed);
    expect(server.opened, 2);
  });

  testWidgets('choosing a timeframe, the two buttons and the chart', (
    tester,
  ) async {
    await openHome(tester);
    await tester.tap(find.text('ETH'));
    await tester.pumpAndSettle();
    expect(find.byType(PriceChart), findsOneWidget);

    await tester.tap(find.text('4h'));
    await tester.pumpAndSettle();
    final toggle = tester.widget<ToggleButtons>(find.byType(ToggleButtons));
    expect(toggle.isSelected, [false, true, false]);

    await tester.tap(find.widgetWithText(FilledButton, 'Sell'));
    await tester.pumpAndSettle();
    expect(find.text('Amount (ETH)'), findsOneWidget); // opened on Sell
  });

  testWidgets('the chart is fetched again after the feed returns', (
    tester,
  ) async {
    final repository = FakeMarketRepository();
    final server = FakeSocketServer();
    await tester.pumpWidget(app(repository, null, server));
    await finishSplash(tester);
    await tester.tap(find.text('ETH'));
    await tester.pumpAndSettle();
    server.send('ETHUSDT', 101);
    await tester.pumpAndSettle();
    expect(repository.candleFetches, 1); // a normal price does not refetch

    server.drop();
    await tester.pump(const Duration(seconds: 2)); // reconnects after 1 s
    server.send('ETHUSDT', 102);
    await tester.pumpAndSettle();
    expect(repository.candleFetches, 2);
  });

  testWidgets('the socket is reopened at once when the network returns', (
    tester,
  ) async {
    final network = FakeConnectivityService(online: false);
    final server = FakeSocketServer();
    await tester.pumpWidget(app(null, network, server));
    await finishSplash(tester);
    final before = server.opened;

    network.change(true);
    await tester.pump();
    expect(server.opened, before + 1);
  });

  Future<void> openTab(WidgetTester tester, String name) async {
    final bar = find.byType(BottomNavigationBar);
    await tester.tap(find.descendant(of: bar, matching: find.text(name)));
    await tester.pumpAndSettle();
  }

  testWidgets('create, edit and delete a strategy', (tester) async {
    final backtests = FakeBacktestRepository();
    await tester.pumpWidget(app(null, null, null, backtests));
    await finishSplash(tester);
    await openTab(tester, 'The Architect');

    await tester.tap(find.text('New strategy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save')); // no name yet
    await tester.pumpAndSettle();
    expect(find.text('Give your strategy a name'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Trend');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('SMA crossover: fast 10, slow 30'), findsOneWidget);

    await tester.tap(find.text('Trend')); // edit
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Trend two');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(backtests.strategies.single.name, 'Trend two');

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(backtests.strategies, isEmpty);
  });

  testWidgets('a fast period above the slow one cannot be saved', (
    tester,
  ) async {
    final backtests = FakeBacktestRepository();
    await tester.pumpWidget(app(null, null, null, backtests));
    await finishSplash(tester);
    await openTab(tester, 'The Architect');
    await tester.tap(find.text('New strategy'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Wrong way round');
    // Drag the fast slider to its maximum (50), above slow (30).
    await tester.drag(find.byKey(const Key('fast')), const Offset(900, 0));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text('The fast period must be smaller than the slow period.'),
      findsOneWidget,
    );
    expect(backtests.strategies, isEmpty);
  });

  testWidgets('running a backtest shows the three result tabs', (tester) async {
    final fakes = Fakes();
    final backtests = FakeBacktestRepository()
      ..strategies.add(
        StrategyConfig(
          id: 7,
          name: 'Hold it',
          type: 'buyAndHold',
          params: const {},
          createdAt: DateTime(2026),
        ),
      );
    await tester.pumpWidget(app(null, null, null, backtests, null, fakes));
    await finishSplash(tester);
    await openTab(tester, 'Deeper Level');

    await tester.ensureVisible(find.text('Run backtest'));
    await tester.tap(find.text('Run backtest'));
    await tester.pumpAndSettle();
    expect(find.text('Results'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);

    await tester.tap(find.text('Trades'));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget);

    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('Max drawdown'), findsOneWidget);
    expect(find.text('100.0%'), findsOneWidget); // one winning trade

    await tester.tap(find.byTooltip('Share'));
    expect(fakes.share.text, startsWith('Dreamfloor backtest: Hold it'));
    expect(fakes.share.text, contains('on BTCUSDT (1h)'));
  });

  testWidgets('the DatePicker changes the start date of a backtest', (
    tester,
  ) async {
    final backtests = FakeBacktestRepository()
      ..strategies.add(
        StrategyConfig(
          id: 1,
          name: 'Hold it',
          type: 'buyAndHold',
          params: const {},
          createdAt: DateTime(2026),
        ),
      );
    await tester.pumpWidget(app(null, null, null, backtests));
    await finishSplash(tester);
    await openTab(tester, 'Deeper Level');

    await tester.tap(find.textContaining('From '));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    // The calendar opens on the current start date's month; pick the 1st.
    await tester.tap(find.text('1'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('From 1/'), findsOneWidget);
  });

  StrategyConfig saved(int id, String name, String type) => StrategyConfig(
    id: id,
    name: name,
    type: type,
    params: const {},
    createdAt: DateTime(2026),
  );

  testWidgets('compare strategies, see the price chart and export CSV', (
    tester,
  ) async {
    final fakes = Fakes();
    final backtests = FakeBacktestRepository()
      ..strategies.addAll([
        saved(1, 'Bands', 'bollinger'),
        saved(2, 'Momentum', 'macd'),
      ]);
    await tester.pumpWidget(app(null, null, null, backtests, null, fakes));
    await finishSplash(tester);
    await openTab(tester, 'Deeper Level');

    await tester.tap(find.widgetWithText(FilterChip, 'Momentum'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Run backtest'));
    await tester.tap(find.text('Run backtest'));
    await tester.pumpAndSettle();
    expect(find.text('Momentum'), findsOneWidget); // the chart legend

    await tester.tap(find.text('Price'));
    await tester.pumpAndSettle();
    expect(find.text('Lower band'), findsOneWidget);

    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.byType(DataTable), findsOneWidget); // the comparison
    expect(find.text('Sharpe ratio'), findsOneWidget);

    await tester.tap(find.byTooltip('Export CSV'));
    expect(fakes.share.fileName, 'dreamfloor_backtest.csv');
    expect(
      fakes.share.fileContents,
      contains('"Bands",Buy and hold,"Momentum"'),
    );
  });

  testWidgets('the optimiser lists settings and saves a copy', (tester) async {
    final backtests = FakeBacktestRepository()
      ..strategies.add(saved(9, 'Trend', 'smaCrossover'));
    await tester.pumpWidget(app(null, null, null, backtests));
    await finishSplash(tester);
    await openTab(tester, 'Deeper Level');

    await tester.ensureVisible(find.text('Optimise settings'));
    await tester.tap(find.text('Optimise settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('combinations for Trend'), findsOneWidget);

    await tester.tap(find.byTooltip('Save as a new strategy').first);
    await tester.pumpAndSettle();
    expect(backtests.strategies.map((s) => s.name), [
      'Trend',
      'Trend (optimised)',
    ]);
  });

  Future<void> openKick(WidgetTester tester) async {
    await openFromDrawer(tester, 'The Kick');
  }

  testWidgets('create an alert, swipe it away and undo', (tester) async {
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await openKick(tester);
    await tester.tap(find.text('New alert'));
    await tester.pumpAndSettle();

    Future<void> save(String price) async {
      await tester.enterText(find.byKey(const Key('target')), price);
      await tester.ensureVisible(find.text('Save alert'));
      await tester.tap(find.text('Save alert'));
      await tester.pumpAndSettle();
    }

    await save('');
    expect(find.text('Enter a price above zero'), findsOneWidget);
    await save('90'); // the fake price is 100
    expect(find.text('Must be higher than the current price'), findsOneWidget);
    await save('120');
    expect(find.text('BTC goes above 120.00'), findsOneWidget);
    expect(find.text('Waiting'), findsOneWidget);

    // Drag the row by its text: a SnackBar is a Dismissible too.
    await tester.drag(
      find.text('BTC goes above 120.00'),
      const Offset(-600, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('No alerts yet.'), findsOneWidget);
    expect(fakes.alerts.alerts, isEmpty);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('BTC goes above 120.00'), findsOneWidget);
  });

  testWidgets('a live price triggers the alert', (tester) async {
    final fakes = Fakes();
    final server = FakeSocketServer();
    await fakes.alerts.add(
      Alert(
        symbol: 'BTCUSDT',
        targetPrice: 120,
        isAbove: true,
        createdAt: DateTime(2026),
      ),
    );
    await tester.pumpWidget(app(null, null, server, null, null, fakes));
    await finishSplash(tester);
    server.send('BTCUSDT', 125);
    await tester.pumpAndSettle();

    expect(fakes.notifications.shown.single, contains('above 120.00'));
    await openKick(tester);
    expect(find.text('Triggered'), findsOneWidget);
  });

  testWidgets('shaking The Dream refreshes the prices', (tester) async {
    final fakes = Fakes();
    final repository = FakeMarketRepository()..fail = true;
    await tester.pumpWidget(app(repository, null, null, null, null, fakes));
    await finishSplash(tester);
    repository.fail = false;

    fakes.shake.shake();
    await tester.pumpAndSettle();
    expect(find.text('Refreshing prices'), findsOneWidget);
    expect(find.text('BTC'), findsOneWidget);
  });

  testWidgets('a long press adds and removes a favourite', (tester) async {
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    Offset at(String coin) => tester.getTopLeft(find.text(coin));
    final firstPlace = at('BTC');
    expect(at('SOL'), isNot(firstPlace));

    await tester.longPress(find.text('SOL'));
    await tester.pumpAndSettle();
    expect(fakes.favourites.symbols, {'SOLUSDT'});
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(at('SOL').dy, firstPlace.dy); // moved to the first row
    expect(at('SOL').dx, lessThan(at('BTC').dx));

    await tester.longPress(find.text('SOL'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star), findsNothing);
  });

  testWidgets('the introduction shows once, with three pages', (tester) async {
    final fakes = Fakes()..settings.onboardingDone = false;
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    expect(find.text('Paper trading'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Backtesting'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(fakes.settings.onboardingDone, isTrue);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });

  testWidgets('a Totem lesson opens', (tester) async {
    await openHome(tester);
    await openFromDrawer(tester, 'Totem');
    expect(find.byType(ExpansionPanelList), findsOneWidget);

    await tester.tap(find.text('Drawdown'));
    await tester.pumpAndSettle();
    expect(find.textContaining('largest fall'), findsOneWidget);
    expect(find.text('Read more'), findsWidgets);
  });

  testWidgets('the theme and notification settings are saved', (tester) async {
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await openFromDrawer(tester, 'Settings');

    await tester.tap(find.byTooltip('Choose theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light').last);
    await tester.pumpAndSettle();
    expect(fakes.settings.themeName, 'light');
    final screen = tester.element(find.byType(ToggleButtons));
    expect(Theme.of(screen).brightness, Brightness.light);

    await tester.tap(find.text('Order fills'));
    await tester.tap(find.text('Shake to refresh'));
    await tester.pumpAndSettle();
    expect(fakes.settings.orderFills, isFalse);
    expect(fakes.settings.priceAlerts, isTrue);
    expect(fakes.settings.shakeToRefresh, isFalse);
  });

  testWidgets('Reset wallet asks first, then clears everything', (
    tester,
  ) async {
    final fakes = Fakes();
    fakes.trading.wallet = Wallet(balance: 500);
    fakes.trading.positions['BTCUSDT'] = Position(
      symbol: 'BTCUSDT',
      quantity: 1,
      averagePrice: 100,
    );
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await openFromDrawer(tester, 'Settings');
    await tester.scrollUntilVisible(
      find.byTooltip('Reset wallet'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Reset wallet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(fakes.trading.wallet.balance, 500);

    await tester.tap(find.byTooltip('Reset wallet'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pumpAndSettle();
    expect(fakes.trading.wallet.balance, 100000);
    expect(fakes.trading.positions, isEmpty);
  });

  testWidgets('Reality Check shows value, allocation and history', (
    tester,
  ) async {
    final fakes = Fakes();
    fakes.trading.filled.add(
      Order(
        symbol: 'BTCUSDT',
        side: OrderSide.buy,
        type: OrderType.market,
        quantity: 0.5,
        price: 100,
        createdAt: DateTime(2026, 3, 5),
        status: OrderStatus.filled,
      ),
    );
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await tester.tap(find.text('Reality Check'));
    await tester.pumpAndSettle();

    expect(find.text('100,000.00 USDT'), findsOneWidget);
    expect(find.byType(AllocationDonut), findsOneWidget);
    // The table is below the chart, so scroll the list down to it.
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('5/3/2026'), findsOneWidget);
  });

  testWidgets('the first-trade walkthrough steps through to the end', (
    tester,
  ) async {
    await openHome(tester);
    await openFromDrawer(tester, 'Totem');
    await tester.tap(find.text('Guide me through my first trade'));
    await tester.pumpAndSettle();
    expect(find.text('Your first trade'), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      // The stepper builds every step's buttons; only one can be tapped.
      await tester.tap(find.text('Next').hitTestable());
      await tester.pumpAndSettle();
    }
    expect(find.text('You have not made a trade yet.'), findsOneWidget);
    await tester.tap(find.text('Finish').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('What is a candle?'), findsOneWidget); // back in Totem
  });

  Future<void> typePin(WidgetTester tester, String pin) async {
    for (final digit in pin.split('')) {
      await tester.tap(find.widgetWithText(OutlinedButton, digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('a saved session opens locked until the PIN is right', (
    tester,
  ) async {
    final fakes = Fakes();
    fakes.lock.pins['u1'] = '1234';
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    expect(find.text('Enter your App PIN'), findsOneWidget);

    await typePin(tester, '9999');
    expect(find.text('Wrong PIN. Tries left: 4'), findsOneWidget);
    await typePin(tester, '1234');
    expect(find.text('Enter your App PIN'), findsNothing);
  });

  testWidgets('a fingerprint unlocks without the PIN', (tester) async {
    final fakes = Fakes();
    fakes.lock.pins['u1'] = '1234';
    fakes.lock.biometric.add('u1');
    fakes.biometrics.accepts = true;
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    expect(find.text('Enter your App PIN'), findsNothing);
  });

  testWidgets('the password fallback signs out and removes the PIN', (
    tester,
  ) async {
    final fakes = Fakes();
    fakes.lock.pins['u1'] = '1234';
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);

    await tester.tap(find.text('Use email and password instead'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(fakes.lock.pins, isEmpty);
  });

  testWidgets('forgot password sends a reset email', (tester) async {
    final account = FakeAccountRepository(signedIn: false);
    await tester.pumpWidget(app(null, null, null, null, account));
    await finishSplash(tester);
    await tester.ensureVisible(find.text('Forgot password?'));
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field0')), 'ali@example.com');
    await tester.tap(find.text('Send link'));
    await tester.pumpAndSettle();
    expect(account.resets, ['ali@example.com']);
  });

  testWidgets('Continue with Google signs in', (tester) async {
    final account = FakeAccountRepository(signedIn: false);
    await tester.pumpWidget(app(null, null, null, null, account));
    await finishSplash(tester);
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });

  testWidgets('Profile saves a username and turns the lock on', (tester) async {
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await openFromDrawer(tester, 'Profile');

    await tester.tap(find.byTooltip('Edit username'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field0')), 'night_owl');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(fakes.profile.username, 'night_owl');
    expect(find.text('night_owl'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('App lock'), 200);
    await tester.ensureVisible(find.text('App lock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('App lock'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field0')), '2468');
    await tester.enterText(find.byKey(const Key('field1')), '2468');
    await tester.tap(find.text('Save PIN'));
    await tester.pumpAndSettle();
    expect(fakes.lock.pins['u1'], '2468');
    // Setting a PIN must not lock the person who is using the app.
    expect(find.text('Enter your App PIN'), findsNothing);
  });

  testWidgets('deleting the account asks for the password', (tester) async {
    final account = FakeAccountRepository();
    await tester.pumpWidget(app(null, null, null, null, account));
    await finishSplash(tester);
    await openFromDrawer(tester, 'Profile');

    Future<void> delete(String password) async {
      await tester.scrollUntilVisible(find.text('Delete account'), 200);
      await tester.ensureVisible(find.text('Delete account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('field0')), password);
      await tester.tap(find.text('Delete forever'));
      await tester.pumpAndSettle();
    }

    await delete('wrong!');
    expect(account.deleted, isFalse);
    expect(find.text('Wrong email or password.'), findsOneWidget);
    // Let the message leave, so that it does not cover the row.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await delete('secret1');
    expect(account.deleted, isTrue);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  // A screen that does not fit throws an overflow error, which fails the
  // test. So this checks every screen in the light theme at the sizes where
  // layouts usually break: a small phone, sideways, and a large font.
  final layouts = {
    'portrait': (const Size(1080, 2400), 1.0),
    'landscape': (const Size(2400, 1080), 1.0),
    'large font': (const Size(1080, 2400), 1.6),
    'largest font': (const Size(1080, 2400), 2.0),
    'small phone': (const Size(720, 1280), 1.3), // 360 dp wide
  };
  for (final layout in layouts.entries) {
    testWidgets('lock and verify screens fit: ${layout.key}', (tester) async {
      tester.view.physicalSize = layout.value.$1;
      tester.view.devicePixelRatio = layout.key == 'small phone' ? 2.0 : 2.625;
      tester.platformDispatcher.textScaleFactorTestValue = layout.value.$2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final fakes = Fakes()..lock.pins['u1'] = '1234';
      final account = FakeAccountRepository()
        ..currentUser = const AppUser(
          uid: 'u1',
          email: 'a.very.long.address@students.example.edu',
          emailVerified: false,
        );
      await tester.pumpWidget(app(null, null, null, null, account, fakes));
      await finishSplash(tester);
      expect(find.text('Verify your email'), findsOneWidget);

      account.linkClicked = true;
      await tester.ensureVisible(find.text("I've verified"));
      await tester.tap(find.text("I've verified"));
      await tester.pumpAndSettle();
      // Verified during this run, so not locked yet. Open again, locked.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(null, null, null, null, FakeAccountRepository(), fakes),
      );
      await finishSplash(tester);
      expect(find.text('Enter your App PIN'), findsOneWidget);
    });

    testWidgets('backtest screens fit: ${layout.key}', (tester) async {
      tester.view.physicalSize = layout.value.$1;
      tester.view.devicePixelRatio = layout.key == 'small phone' ? 2.0 : 2.625;
      tester.platformDispatcher.textScaleFactorTestValue = layout.value.$2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final backtests = FakeBacktestRepository()
        ..strategies.addAll([
          saved(8, 'A strategy with a long name', 'macd'),
          saved(9, 'Another quite long name', 'rsi'),
        ]);
      await tester.pumpWidget(app(null, null, null, backtests));
      await finishSplash(tester);
      await openTab(tester, 'Deeper Level');

      Future<void> press(String text) async {
        await tester.scrollUntilVisible(
          find.text(text),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text(text));
        await tester.pumpAndSettle();
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      await press('Another quite long name'); // compare with it
      await press('Run backtest');
      for (final tab in ['Price', 'Trades', 'Stats', 'Chart']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      await press('Optimise settings');
      expect(find.text('Optimiser'), findsOneWidget);
    });

    testWidgets('every screen fits: ${layout.key}, light theme', (
      tester,
    ) async {
      tester.view.physicalSize = layout.value.$1;
      // A small phone is 360 dp wide: 720 px at a ratio of 2.
      tester.view.devicePixelRatio = layout.key == 'small phone' ? 2.0 : 2.625;
      tester.platformDispatcher.textScaleFactorTestValue = layout.value.$2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final fakes = Fakes()..settings.themeName = 'light';
      fakes.alerts.alerts.add(
        Alert(
          id: 1,
          symbol: 'BTCUSDT',
          targetPrice: 90000,
          isAbove: true,
          createdAt: DateTime(2026, 1, 1),
        ),
      );
      await tester.pumpWidget(app(null, null, null, null, null, fakes));
      await finishSplash(tester);

      // A coin's detail screen, and the order sheet on it. Sideways it shows
      // only the chart, so there is no Buy button there.
      await tester.ensureVisible(find.text('BTC'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BTC'));
      await tester.pumpAndSettle();
      if (layout.key != 'landscape') {
        await tester.tap(find.widgetWithText(FilledButton, 'Buy'));
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.text('Review order'))).pop();
        await tester.pumpAndSettle();
      }
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Search coins'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      final bar = find.byType(BottomNavigationBar);
      for (final tab in [
        'The Dream',
        'Deeper Level',
        'The Architect',
        'Reality Check',
      ]) {
        await tester.tap(find.descendant(of: bar, matching: find.text(tab)));
        await tester.pumpAndSettle();
      }
      for (final item in [
        'Profile',
        'Totem',
        'Progress',
        'Replay mode',
        'The Kick',
        'Settings',
      ]) {
        await openFromDrawer(tester, item);
        if (item == 'Profile') {
          await tester.scrollUntilVisible(find.text('Delete account'), 200);
        }
        if (item == 'Totem') {
          await tester.scrollUntilVisible(find.text('Drawdown'), 200);
          await tester.ensureVisible(find.text('Drawdown'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Drawdown'));
          await tester.pumpAndSettle();
          // The list builds its rows lazily, so scroll the button into view.
          await tester.scrollUntilVisible(
            find.text('Guide me through my first trade'),
            200,
          );
          await tester.ensureVisible(
            find.text('Guide me through my first trade'),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Guide me through my first trade'));
          await tester.pumpAndSettle();
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  }

  testWidgets('a phone turned sideways shows the chart full screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await openHome(tester);
    await tester.tap(find.text('ETH'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Buy'), findsOneWidget);

    tester.view.physicalSize = const Size(2400, 1080);
    await tester.pumpAndSettle();
    expect(find.byType(PriceChart), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Buy'), findsNothing);
    expect(find.byType(AppBar), findsNothing);

    tester.view.physicalSize = const Size(1080, 2400);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Buy'), findsOneWidget);
  });

  testWidgets('each coin card draws a sparkline and is a Hero', (tester) async {
    await openHome(tester);
    expect(find.byType(Sparkline), findsNWidgets(5));
    expect(find.bySemanticsLabel(RegExp('24 hour trend up')), findsWidgets);
    final tags = tester.widgetList<Hero>(find.byType(Hero)).map((h) => h.tag);
    expect(tags, contains('coin-ETHUSDT'));
  });

  testWidgets('a filled order and a fired alert vibrate the phone', (
    tester,
  ) async {
    // Records what the app asks the platform to do.
    final buzzes = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          buzzes.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final fakes = Fakes();
    fakes.alerts.alerts.add(
      Alert(
        id: 1,
        symbol: 'ETHUSDT',
        targetPrice: 200,
        isAbove: true,
        createdAt: DateTime(2026, 1, 1),
      ),
    );
    final server = FakeSocketServer();
    await tester.pumpWidget(app(null, null, server, null, null, fakes));
    await finishSplash(tester);
    expect(buzzes, isEmpty);

    server.send('ETHUSDT', 201);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(buzzes, [null]); // the plain, longer buzz

    await tester.tap(find.text('ETH'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Buy'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '1001');
    await tester.ensureVisible(find.text('Review order'));
    await tester.tap(find.text('Review order'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(buzzes, [null, 'HapticFeedbackType.mediumImpact']);
  });

  testWidgets('a stop-loss set on a position sells it at that price', (
    tester,
  ) async {
    final fakes = Fakes();
    fakes.trading.positions['ETHUSDT'] = Position(
      symbol: 'ETHUSDT',
      quantity: 2,
      averagePrice: 100,
    );
    final server = FakeSocketServer();
    await tester.pumpWidget(app(null, null, server, null, null, fakes));
    await finishSplash(tester);

    final shield = find.byTooltip('Stop-loss and take-profit');
    await tester.scrollUntilVisible(
      shield,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(shield);
    await tester.pumpAndSettle();
    await tester.tap(shield);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('stop')), '150');
    await tester.tap(find.text('Save targets'));
    await tester.pumpAndSettle();
    expect(
      find.text('The stop-loss must be below the current price.'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('stop')), '90');
    await tester.tap(find.text('Save targets'));
    await tester.pumpAndSettle();
    expect(find.text('Stop 90.00'), findsOneWidget);

    server.send('ETHUSDT', 95);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(fakes.trading.positions['ETHUSDT']!.quantity, 2);

    server.send('ETHUSDT', 89);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(fakes.trading.positions['ETHUSDT']!.quantity, 0);
    expect(fakes.trading.filled.single.price, 89);
    expect(fakes.notifications.shown.single, contains('Sold 2 ETH'));
  });

  testWidgets('a searched coin can be starred and then streams', (
    tester,
  ) async {
    final fakes = Fakes();
    final server = FakeSocketServer();
    await tester.pumpWidget(app(null, null, server, null, null, fakes));
    await finishSplash(tester);

    await tester.tap(find.byTooltip('Search coins'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search')), 'dog');
    await tester.pumpAndSettle();
    expect(find.text('ADA'), findsNothing);
    await tester.tap(find.byTooltip('Add DOGE to favourites'));
    await tester.pumpAndSettle();
    expect(fakes.favourites.symbols, {'DOGEUSDT'});
    expect(server.opened, 2); // reconnected with the new coin

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('DOGE'), findsOneWidget);
    server.send('DOGEUSDT', 0.25);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('0.2500'), findsOneWidget);
  });

  testWidgets('a trade gets a mood and a note in the journal', (tester) async {
    final fakes = Fakes();
    fakes.trading.filled.add(
      Order(
        id: 1,
        symbol: 'BTCUSDT',
        side: OrderSide.buy,
        type: OrderType.market,
        quantity: 0.5,
        price: 100,
        createdAt: DateTime(2026, 3, 5),
        status: OrderStatus.filled,
      ),
    );
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await tester.tap(find.text('Reality Check'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    await tester.tap(find.text('5/3/2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Greedy'));
    await tester.enterText(find.byKey(const Key('note')), 'Chased the pump');
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();

    expect(fakes.journal.entries[1]!.mood, Mood.greedy);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Greedy: 1'), findsOneWidget);
    expect(find.text('Greedy - Chased the pump'), findsOneWidget);
  });

  testWidgets('rupees use the downloaded rate, or one typed by hand', (
    tester,
  ) async {
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    expect(find.textContaining('PKR'), findsNothing);

    await openFromDrawer(tester, 'Settings');
    await tester.scrollUntilVisible(
      find.text('Show values in rupees'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Show values in rupees'));
    await tester.pumpAndSettle();
    expect(find.text('1 USDT = 280.00 PKR'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('≈ PKR 28,000,000.00'), findsOneWidget);

    await openFromDrawer(tester, 'Settings');
    await tester.scrollUntilVisible(
      find.byTooltip('Type a rate'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byTooltip('Type a rate'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Type a rate'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('rate')), '300');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(fakes.settings.pkrRate, 300);
  });

  testWidgets('a quiz is scored, saved and shown in Totem', (tester) async {
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await openFromDrawer(tester, 'Totem');

    await tester.tap(find.text('What is a candle?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take the quiz').first);
    await tester.pumpAndSettle();
    for (final question in Lesson.all.first.questions) {
      final answer = find.text(question.options[question.answer]);
      await tester.scrollUntilVisible(answer, 200);
      await tester.tap(answer);
      await tester.pump();
    }
    await tester.scrollUntilVisible(find.text('Check my answers'), 200);
    await tester.tap(find.text('Check my answers'));
    await tester.pumpAndSettle();

    expect(find.text('You got 3 of 3.'), findsOneWidget);
    expect(fakes.progress.saved.quizScores['What is a candle?'], 3);
    expect(fakes.progress.saved.xp, greaterThanOrEqualTo(30));

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Quiz best: 3 of 3'), findsOneWidget);
  });

  testWidgets('replay and progress screens work and fit at large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    navigator.pushNamed(AppRoutes.replay);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Start replay'), 200);
    await tester.tap(find.text('Start replay'));
    await tester.pumpAndSettle();
    expect(find.textContaining('candles to go'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Buy 50%'), 150);
    await tester.ensureVisible(find.text('Buy 50%'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buy 50%'));
    await tester.pumpAndSettle();
    expect(fakes.progress.saved.xp, greaterThanOrEqualTo(5));
    // The real portfolio is untouched.
    expect(fakes.trading.filled, isEmpty);

    navigator.pop();
    navigator.pushNamed(AppRoutes.progress);
    await tester.pumpAndSettle();
    expect(find.text('Level 1'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Scholar'), 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a typed voice order only fills in the form', (tester) async {
    final fakes = Fakes();
    final server = FakeSocketServer();
    await tester.pumpWidget(app(null, null, server, null, null, fakes));
    await finishSplash(tester);

    await tester.tap(find.byTooltip('Voice order'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('command')), 'hello');
    await tester.tap(find.text('Fill in the order'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Not understood'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('command')),
      'buy 500 USDT of bitcoin',
    );
    await tester.pump();
    expect(find.text('Buy 500 USDT of BTC'), findsOneWidget);
    await tester.tap(find.text('Fill in the order'));
    await tester.pumpAndSettle();

    expect(find.text('Review order'), findsOneWidget);
    final amount = tester.widget<TextFormField>(
      find.byKey(const Key('amount')),
    );
    expect(amount.controller!.text, '500.00');
    // Nothing is traded until the user confirms.
    expect(fakes.trading.filled, isEmpty);
    expect(fakes.trading.wallet.balance, Wallet.startingBalance);
  });

  testWidgets('the home widget follows the portfolio and the login', (
    tester,
  ) async {
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    expect(fakes.settings.signedIn, isTrue);
    expect(fakes.homeWidget.saved!.total, Wallet.startingBalance);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(fakes.settings.signedIn, isFalse);
    expect(fakes.homeWidget.saved, isNull);
  });

  testWidgets('a low battery slows redraws and stops animations', (
    tester,
  ) async {
    final fakes = Fakes();
    final server = FakeSocketServer();
    await tester.pumpWidget(app(null, null, server, null, null, fakes));
    await finishSplash(tester);
    // This test is about animations, so switch reduce motion off again. From
    // here pump() is used: endless animations never "settle".
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    Future<void> wait() async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    await wait();
    bool still() => MediaQuery.disableAnimationsOf(
      tester.element(find.byType(BottomNavigationBar)),
    );
    expect(still(), isFalse);

    fakes.battery.changes.add(true);
    await wait();
    expect(still(), isTrue);
    expect(find.textContaining('Low battery'), findsOneWidget);

    fakes.battery.changes.add(false);
    await wait();
    expect(still(), isFalse);
  });

  testWidgets('a scanned strategy is saved only after a yes', (tester) async {
    final backtests = FakeBacktestRepository();
    final fakes = Fakes()
      ..scannedCode =
          '{"app":"dreamfloor","v":1,"name":"From a friend",'
          '"type":"rsi",'
          '"params":{"period":14,"oversold":30,"overbought":70}}';
    await tester.pumpWidget(app(null, null, null, backtests, null, fakes));
    await finishSplash(tester);
    await tester.tap(find.text('The Architect'));
    await tester.pumpAndSettle();

    Future<void> scan() async {
      await tester.tap(find.text('Scan QR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pretend scan'));
      await tester.pumpAndSettle();
    }

    await scan();
    expect(find.text('Save this strategy?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await backtests.loadStrategies(), isEmpty);

    await scan();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect((await backtests.loadStrategies()).single.name, 'From a friend');

    // The QR button shows it again as a code.
    await tester.tap(find.byTooltip('Share as QR code'));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    fakes.scannedCode = 'https://example.com';
    // Wait for the "saved" message to leave the bottom of the screen.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await scan();
    expect(
      find.text('This is not a Dreamfloor strategy code.'),
      findsOneWidget,
    );
    expect(await backtests.loadStrategies(), hasLength(1));
  });

  testWidgets('the leaderboard shows the user only after joining', (
    tester,
  ) async {
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await openFromDrawer(tester, 'Leaderboard');

    expect(find.text('sara'), findsOneWidget);
    expect(fakes.leaderboard.entries.keys, ['u9']); // nothing published yet

    await tester.tap(find.text('Join the leaderboard'));
    await tester.pumpAndSettle();
    expect(find.text('ali_trades (you)'), findsOneWidget);
    expect(fakes.leaderboard.record.optedIn, isTrue);
    expect(find.textContaining('@'), findsNothing);
    final start = fakes.leaderboard.record.startValue;
    expect(start, greaterThan(0));

    // Leaving removes the line but keeps the week's starting value.
    final context = tester.element(find.text('ali_trades (you)'));
    await context.read<LeaderboardViewModel>().leave();
    await tester.pumpAndSettle();
    expect(fakes.leaderboard.entries.keys, ['u9']);
    expect(fakes.leaderboard.record.optedIn, isFalse);
    expect(fakes.leaderboard.record.startValue, start);
  });

  testWidgets('joining needs a username', (tester) async {
    final fakes = Fakes()..leaderboard.username = '';
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await openFromDrawer(tester, 'Leaderboard');
    await tester.tap(find.text('Join the leaderboard'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a username in Profile first.'), findsOneWidget);
    expect(find.text('Join the leaderboard'), findsOneWidget);
    expect(fakes.leaderboard.entries.keys, ['u9']);
  });

  testWidgets('choosing Urdu translates and mirrors the app', (tester) async {
    final fakes = Fakes();
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await openFromDrawer(tester, 'Settings');
    await tester.tap(find.byTooltip('Choose language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اردو').last);
    await tester.pumpAndSettle();

    expect(fakes.settings.languageCode, 'ur');
    expect(find.text('ترتیبات'), findsOneWidget); // the title, Settings
    expect(
      Directionality.of(tester.element(find.text('ترتیبات'))),
      TextDirection.rtl,
    );
    // A number keeps its own left-to-right order inside Urdu text.
    Navigator.of(tester.element(find.text('ترتیبات'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('\u2066100,000.00 USDT\u2069'), findsOneWidget);
  });

  testWidgets('every tab and drawer screen lays out in Urdu', (tester) async {
    // A phone-sized screen, where a long translation could overflow.
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fakes = Fakes()..settings.languageCode = 'ur';
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);

    final bar = find.byType(BottomNavigationBar);
    for (final tab in ['گہری سطح', 'معمار', 'حقیقت', 'خواب']) {
      await tester.tap(find.descendant(of: bar, matching: find.text(tab)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }

    final scaffold = tester.state<ScaffoldState>(find.byType(Scaffold).first);
    for (final item in [
      'پروفائل',
      'ٹوٹم',
      'پیش رفت',
      'ری پلے موڈ',
      'لیڈر بورڈ',
      'جھٹکا',
      'ترتیبات',
    ]) {
      scaffold.openDrawer();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(item));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: item);
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a tap skips the splash', (tester) async {
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Trade in the dream. Win in reality.'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    // The fade-through takes 300 ms; the splash is 2.2 s without the tap.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Trade in the dream. Win in reality.'), findsNothing);
    // The splash's safety timeout must still be allowed to finish.
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('the menu shows the level, groups and badge counts', (
    tester,
  ) async {
    final fakes = Fakes();
    fakes.alerts.alerts.addAll([
      for (final price in [10.0, 20.0])
        Alert(
          id: price.toInt(),
          symbol: 'BTCUSDT',
          targetPrice: price,
          isAbove: false, // the fake prices stay above, so they wait
          createdAt: DateTime(2026),
        ),
    ]);
    await tester.pumpWidget(app(null, null, null, null, null, fakes));
    await finishSplash(tester);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    expect(find.byType(XpAvatar), findsOneWidget);
    expect(find.text('Portfolio value'), findsOneWidget);
    for (final caption in ['ACCOUNT', 'LEARN', 'TOOLS', 'COMMUNITY', 'APP']) {
      await tester.scrollUntilVisible(
        find.text(caption),
        100,
        scrollable: find
            .descendant(
              of: find.byType(Drawer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text(caption), findsOneWidget);
    }
    // Two active alerts on The Kick; today's challenge is waiting.
    final kick = find.widgetWithText(ListTile, 'The Kick');
    expect(find.descendant(of: kick, matching: find.text('2')), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Progress'),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    // The theme button switches to the other theme.
    expect(fakes.settings.themeName, 'dark');
    await tester.tap(find.byTooltip('Switch to light theme'));
    await tester.pumpAndSettle();
    expect(fakes.settings.themeName, 'light');
  });

  testWidgets('Optimiser in the menu opens Deeper Level', (tester) async {
    await openHome(tester);
    await openFromDrawer(tester, 'Optimiser');
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Deeper Level'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the pill in the bottom bar follows the selected tab', (
    tester,
  ) async {
    await openHome(tester);
    final pill = find.byKey(const Key('tab-pill'));
    final first = tester.getRect(pill);
    expect(first.height, greaterThan(20)); // it is really drawn
    // The selected tab's label and icon sit fully inside the pill.
    final label = tester.getRect(
      find.descendant(
        of: find.byType(BottomNavigationBar),
        matching: find.text('The Dream'),
      ),
    );
    final icon = tester.getRect(find.byIcon(Icons.candlestick_chart));
    for (final part in [label, icon]) {
      expect(first.contains(part.topLeft), isTrue, reason: '$part in $first');
      expect(first.contains(part.bottomRight), isTrue, reason: '$part');
    }
    final bar = find.byType(BottomNavigationBar);
    await tester.tap(
      find.descendant(of: bar, matching: find.text('Reality Check')),
    );
    await tester.pumpAndSettle();
    final last = tester.getRect(pill);
    // From under the first tab to under the last one.
    expect(first.center.dx, lessThan(tester.getCenter(bar).dx));
    expect(last.center.dx, greaterThan(tester.getCenter(bar).dx));
    expect(last.width, closeTo(first.width, 0.1));
  });
}
