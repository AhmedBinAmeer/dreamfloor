import 'dart:io';

import 'package:dreamfloor/models/progress.dart';
import 'package:dreamfloor/engine/trading_engine.dart';
import 'package:dreamfloor/models/alert.dart';
import 'package:dreamfloor/models/candle.dart';
import 'package:dreamfloor/models/journal_entry.dart';
import 'package:dreamfloor/models/order.dart';
import 'package:dreamfloor/models/position.dart';
import 'package:dreamfloor/models/strategy_config.dart';
import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/models/wallet.dart';
import 'package:dreamfloor/repositories/trading_repository.dart';
import 'package:dreamfloor/services/database_helper.dart';
import 'package:dreamfloor/viewmodels/trading_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  final db = DatabaseHelper.instance;
  late Directory folder;

  // sqflite normally needs a phone. The ffi version runs SQLite on the PC.
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  // Every test starts with a new, empty database in a temporary folder.
  setUp(() async {
    folder = Directory.systemTemp.createTempSync('dreamfloor_test');
    await databaseFactory.setDatabasesPath(folder.path);
  });

  tearDown(() async {
    await db.close();
    folder.deleteSync(recursive: true);
  });

  Candle candle(int hour, {double close = 10}) => Candle(
    openTime: DateTime(2026, 1, 1, hour),
    open: 9,
    high: 11,
    low: 8,
    close: close,
    volume: 100,
  );

  test('candles: insert, fetch, update, delete', () async {
    await db.insertCandles('BTCUSDT', '1h', [candle(2), candle(1), candle(3)]);
    var saved = await db.fetchCandles('BTCUSDT', '1h', limit: 2);
    expect(saved.map((c) => c.openTime.hour), [2, 3]); // newest, oldest first

    // Saving the same candle again replaces it.
    await db.insertCandles('BTCUSDT', '1h', [candle(3, close: 12)]);
    expect((await db.fetchCandles('BTCUSDT', '1h')).length, 3);

    expect(await db.updateCandle('BTCUSDT', '1h', candle(3, close: 15)), 1);
    saved = await db.fetchCandles('BTCUSDT', '1h');
    expect(saved.last.close, 15);

    expect(await db.deleteCandles('BTCUSDT', '1h'), 3);
    expect(await db.fetchCandles('BTCUSDT', '1h'), isEmpty);
  });

  test('tickers: insert, fetch, update, delete', () async {
    Ticker ticker(double price) => Ticker(
      symbol: 'ETHUSDT',
      price: price,
      changePercent: -1,
      high: 5,
      low: 1,
      volume: 2,
    );
    await db.insertTicker(ticker(3));
    expect((await db.fetchTickers()).single.price, 3);
    await db.updateTicker(ticker(4));
    expect((await db.fetchTickers()).single.price, 4);
    await db.deleteTicker('ETHUSDT');
    expect(await db.fetchTickers(), isEmpty);
  });

  test('wallet starts at 100,000 and reopening keeps the balance', () async {
    expect((await db.fetchWallet())!.balance, 100000);

    await db.updateWallet(Wallet(balance: 500));
    await db.close(); // like closing and reopening the app
    expect((await db.fetchWallet())!.balance, 500);

    await db.deleteWallet();
    expect(await db.fetchWallet(), isNull);
    await db.insertWallet(Wallet());
    expect((await db.fetchWallet())!.balance, 100000);
  });

  test('orders: insert, fetch, update, delete', () async {
    Order order({int? id, double quantity = 1}) => Order(
      id: id,
      symbol: 'BTCUSDT',
      side: OrderSide.sell,
      type: OrderType.limit,
      quantity: quantity,
      price: 50,
      createdAt: DateTime(2026),
    );
    final id = await db.insertOrder(order());
    final saved = (await db.fetchOrders()).single;
    expect(saved.id, id);
    expect(saved.side, OrderSide.sell);

    await db.updateOrder(order(id: id, quantity: 2));
    expect((await db.fetchOrders()).single.quantity, 2);
    await db.deleteOrder(id);
    expect(await db.fetchOrders(), isEmpty);
  });

  test('positions: insert, fetch, update, delete', () async {
    await db.insertPosition(
      Position(symbol: 'SOLUSDT', quantity: 1, averagePrice: 20),
    );
    expect((await db.fetchPositions()).single.cost, 20);
    await db.updatePosition(
      Position(symbol: 'SOLUSDT', quantity: 3, averagePrice: 20),
    );
    expect((await db.fetchPositions()).single.quantity, 3);
    await db.deletePosition('SOLUSDT');
    expect(await db.fetchPositions(), isEmpty);
  });

  test('strategies: insert, fetch, update, delete', () async {
    StrategyConfig strategy({int? id, String name = 'Trend'}) => StrategyConfig(
      id: id,
      name: name,
      type: 'smaCrossover',
      params: const {'fast': 10, 'slow': 30},
      createdAt: DateTime(2026),
    );
    final id = await db.insertStrategy(strategy());
    expect((await db.fetchStrategies()).single.params['slow'], 30);
    await db.updateStrategy(strategy(id: id, name: 'New name'));
    expect((await db.fetchStrategies()).single.name, 'New name');
    await db.deleteStrategy(id);
    expect(await db.fetchStrategies(), isEmpty);
  });

  test('alerts: insert, fetch, update, delete', () async {
    Alert alert({int? id, bool isActive = true}) => Alert(
      id: id,
      symbol: 'XRPUSDT',
      targetPrice: 1,
      isAbove: true,
      isActive: isActive,
      createdAt: DateTime(2026),
    );
    final id = await db.insertAlert(alert());
    expect((await db.fetchAlerts()).single.isAbove, isTrue);
    await db.updateAlert(alert(id: id, isActive: false));
    expect((await db.fetchAlerts()).single.isActive, isFalse);
    await db.deleteAlert(id);
    expect(await db.fetchAlerts(), isEmpty);
  });

  test('a trade is saved in full and survives reopening', () async {
    final repository = TradingRepository(db);
    final engine = TradingEngine();
    Future<void> trade(OrderSide side, double quantity) async {
      await repository.saveTrade(
        engine.placeOrder(
          symbol: 'BTCUSDT',
          side: side,
          type: OrderType.market,
          quantity: quantity,
          marketPrice: 100,
          wallet: await repository.loadWallet(),
          position: (await repository.loadPositions())['BTCUSDT'],
          pending: await repository.loadPendingOrders(),
          now: DateTime(2026),
        ),
      );
    }

    await trade(OrderSide.buy, 10);
    await db.close();
    expect((await repository.loadWallet()).balance, closeTo(98999, 0.001));
    expect((await repository.loadPositions())['BTCUSDT']!.quantity, 10);

    await trade(OrderSide.sell, 10); // selling everything removes the row
    expect(await repository.loadPositions(), isEmpty);
    expect((await db.fetchOrders()).length, 2);
  });

  test('a pending order fills once when the price reaches it', () async {
    final trading = TradingViewModel(TradingRepository(db));
    await trading.load();
    await trading.placeOrder(
      symbol: 'BTCUSDT',
      side: OrderSide.buy,
      type: OrderType.limit,
      quantity: 10,
      marketPrice: 100,
      limitPrice: 90,
    );

    await trading.checkPendingOrders({'BTCUSDT': 95}); // not reached yet
    expect(trading.pendingOrders.length, 1);

    // Two price updates at the same moment must not buy twice.
    await Future.wait([
      trading.checkPendingOrders({'BTCUSDT': 89}),
      trading.checkPendingOrders({'BTCUSDT': 89}),
    ]);
    expect(trading.pendingOrders, isEmpty);
    expect(trading.positions.single.quantity, 10);
    expect(trading.wallet.balance, closeTo(100000 - 900.9, 0.001));
    expect((await db.fetchOrders()).single.status, OrderStatus.filled);
  });

  test('targets, coins and journal entries are saved', () async {
    await db.insertPosition(
      Position(
        symbol: 'DOGEUSDT',
        quantity: 10,
        averagePrice: 0.1,
        stopLoss: 0.05,
      ),
    );
    final saved = (await db.fetchPositions()).singleWhere(
      (p) => p.symbol == 'DOGEUSDT',
    );
    expect(saved.stopLoss, 0.05);
    expect(saved.takeProfit, isNull);

    await db.replaceCoins(['ETHUSDT', 'ADAUSDT']);
    await db.replaceCoins(['BTCUSDT', 'ADAUSDT']); // replaces the old list
    expect(await db.fetchCoins(), ['ADAUSDT', 'BTCUSDT']);

    const entry = JournalEntry(orderId: 7, mood: Mood.greedy, note: 'FOMO');
    await db.saveJournalEntry(entry);
    expect((await db.fetchJournal()).single.mood, Mood.greedy);
    await db.resetPortfolio(); // the trades go, so their notes go too
    expect(await db.fetchJournal(), isEmpty);
  });

  test(
    'progress and quiz scores are saved, and cleared with the user',
    () async {
      expect((await db.fetchProgress()).xp, 0);
      final progress = Progress(
        xp: 120,
        badges: {Achievement.firstTrade, Achievement.scholar},
        streak: 3,
        lastChallengeDay: DateTime(2026, 3, 9),
        quizScores: {'Drawdown': 2},
      );
      await db.saveProgress(progress);
      await db.close(); // as after restarting the app
      expect((await db.fetchProgress()).toJson(), progress.toJson());

      await db.clearUserData();
      expect((await db.fetchProgress()).toJson(), const Progress().toJson());
    },
  );
}
