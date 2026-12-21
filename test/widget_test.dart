import 'package:dreamfloor/main.dart';
import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/views/screens/price_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_market_repository.dart';

/// Moves the fake clock past the splash screen. Tests never draw real frames,
/// so the splash first hits its 5 s timeout and then waits its 2 s.
Future<void> finishSplash(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
}

/// The app with made-up prices, so tests never use the internet.
Widget app([
  FakeMarketRepository? repository,
  FakeConnectivityService? connectivity,
]) => DreamfloorApp(
  marketRepository: repository ?? FakeMarketRepository(),
  connectivityService: connectivity ?? FakeConnectivityService(),
);

/// Starts the app and waits for the splash screen to finish.
Future<void> openHome(WidgetTester tester) async {
  await tester.pumpWidget(app());
  await finishSplash(tester);
}

void main() {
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
      'Deeper Level': 'Backtesting',
      'The Architect': 'Strategy builder',
      'Reality Check': 'Portfolio and results',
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
      'Totem': 'Learning mode',
      'The Kick': 'Price alerts',
      'Settings': 'Preferences',
    };

    for (final item in items.entries) {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item.key));
      await tester.pumpAndSettle();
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
}
