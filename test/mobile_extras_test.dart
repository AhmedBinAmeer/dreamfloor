import 'package:dreamfloor/app/background_task.dart';
import 'package:dreamfloor/engine/voice_parser.dart';
import 'package:dreamfloor/models/alert.dart';
import 'package:dreamfloor/models/order.dart';
import 'package:dreamfloor/models/position.dart';
import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/models/portfolio_summary.dart';
import 'package:dreamfloor/models/wallet.dart';
import 'package:dreamfloor/repositories/home_widget_repository.dart';
import 'package:dreamfloor/services/home_widget_service.dart';
import 'package:dreamfloor/viewmodels/alert_view_model.dart';
import 'package:dreamfloor/viewmodels/live_price_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_market_repository.dart';

void main() {
  group('voice orders', () {
    String? read(String text) {
      final order = parseVoiceOrder(text);
      if (order == null) return null;
      return '${order.side.name} ${order.amount} '
          '${order.inUsdt ? 'USDT' : 'coins'} ${order.symbol}';
    }

    test('money and coin amounts are told apart', () {
      expect(read('Buy 500 USDT of bitcoin'), 'buy 500.0 USDT BTCUSDT');
      expect(read('buy 500 dollars worth of ether'), 'buy 500.0 USDT ETHUSDT');
      expect(read(r'buy $1,500 of Solana'), 'buy 1500.0 USDT SOLUSDT');
      expect(read('sell 0.5 ethereum'), 'sell 0.5 coins ETHUSDT');
      expect(read('please sell 100 usdt of ripple'), 'sell 100.0 USDT XRPUSDT');
      expect(read('buy 2 BNB.'), 'buy 2.0 coins BNBUSDT');
      expect(parseVoiceOrder('buy 2 bnb')!.side, OrderSide.buy);
    });

    test('anything unclear is refused', () {
      for (final text in [
        '',
        'bitcoin',
        'buy bitcoin',
        'buy 500',
        '500 usdt of bitcoin',
        'buy or sell 5 bitcoin',
        'buy 0 bitcoin',
        'buy 5 bitcoin and ethereum',
        'buy 5 or 6 bitcoin',
        'buy 500 usdt of dogecoin',
      ]) {
        expect(parseVoiceOrder(text), isNull, reason: text);
      }
    });
  });

  group('background check', () {
    late FakeAlertRepository alerts;
    late FakeNotificationService notifications;
    late FakeSettingsRepository settings;
    late FakeTradingRepository trading;
    late FakeHomeWidgetRepository widget;

    setUp(() {
      alerts = FakeAlertRepository();
      notifications = FakeNotificationService();
      settings = FakeSettingsRepository()..signedIn = true;
      trading = FakeTradingRepository();
      widget = FakeHomeWidgetRepository();
      alerts.alerts.add(
        Alert(
          id: 1,
          symbol: 'BTCUSDT',
          targetPrice: 1,
          isAbove: true, // any price is above 1
          createdAt: DateTime(2026),
        ),
      );
    });

    Future<void> run({bool batterySaver = false}) => runBackgroundCheck(
      settings: settings,
      batterySaver: batterySaver,
      market: FakeMarketRepository(),
      alerts: AlertViewModel(alerts, notifications),
      trading: trading,
      widget: widget,
      now: DateTime(2026, 3, 1, 12),
    );

    test('fires a reached alert once and refreshes the widget', () async {
      trading.positions['ETHUSDT'] = Position(
        symbol: 'ETHUSDT',
        quantity: 1,
        averagePrice: 10,
      );
      await run();
      expect(notifications.shown, hasLength(1));
      expect(notifications.permissionRequests, 0); // there is no screen
      expect(alerts.alerts.single.isActive, isFalse);
      expect(widget.saved, isNotNull);

      await run();
      expect(notifications.shown, hasLength(1));
    });

    test('does nothing when logged out or saving battery', () async {
      await run(batterySaver: true);
      settings.signedIn = false;
      await run();
      expect(notifications.shown, isEmpty);
      expect(widget.saved, isNull);
    });

    test('leaves alerts waiting while they are switched off', () async {
      settings.priceAlerts = false;
      await run();
      expect(notifications.shown, isEmpty);
      expect(alerts.alerts.single.isActive, isTrue);
    });
  });

  testWidgets('a low battery redraws prices at most every five seconds', (
    tester,
  ) async {
    final live = LivePriceViewModel(
      FakeSocketServer().socket(),
      FakeMarketRepository(),
      FakeConnectivityService(),
    );
    var redraws = 0;
    live.addListener(() => redraws++);
    Ticker price(double value) => Ticker(
      symbol: 'BTCUSDT',
      price: value,
      changePercent: 0,
      high: value,
      low: value,
      volume: 1,
    );

    live.slowUpdates = true;
    for (var i = 1; i <= 10; i++) {
      live.addFetched([price(i.toDouble())]);
    }
    expect(redraws, 0);
    await tester.pump(LivePriceViewModel.slowInterval);
    expect(redraws, 1);
    expect(live.latest('BTCUSDT')!.price, 10); // nothing was lost
    live.dispose();
  });

  test('a loss too small to show is not painted as a loss', () async {
    final service = FakeHomeWidgetService();
    final summary = PortfolioSummary(Wallet(balance: 99999.24), [], {});
    await HomeWidgetRepository(service).save(summary, DateTime(2026, 1, 1, 9));
    expect(service.change, '+0.00% since start, at 09:00');
    expect(service.isUp, isTrue);
  });
}

class FakeHomeWidgetService implements HomeWidgetService {
  String? change;
  bool? isUp;

  @override
  Future<void> show({
    required String value,
    required String change,
    required bool isUp,
  }) async {
    this.change = change;
    this.isUp = isUp;
  }
}
