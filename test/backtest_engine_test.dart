import 'package:dreamfloor/engine/backtest_engine.dart';
import 'package:dreamfloor/models/candle.dart';
import 'package:dreamfloor/strategies/buy_and_hold.dart';
import 'package:dreamfloor/strategies/strategy.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Gives exactly the signals a test asks for.
class Script extends Strategy {
  Script(this.plan);

  final Map<int, Signal> plan; // candle index -> signal

  @override
  int get warmup => 0;

  @override
  List<Signal> signals(List<Candle> candles) => [
    for (var i = 0; i < candles.length; i++) plan[i] ?? Signal.hold,
  ];
}

/// Each pair is (open, close).
List<Candle> candles(List<(double, double)> prices) => [
  for (var i = 0; i < prices.length; i++)
    Candle(
      openTime: DateTime(2026).add(Duration(days: i)),
      open: prices[i].$1,
      high: prices[i].$1 + prices[i].$2,
      low: 0,
      close: prices[i].$2,
      volume: 1,
    ),
];

void main() {
  BacktestResult run(
    List<(double, double)> prices,
    Strategy strategy, {
    int startIndex = 0,
  }) {
    return BacktestEngine().run(
      BacktestRequest(
        candles: candles(prices),
        strategy: strategy,
        startBalance: 1001,
        startIndex: startIndex,
      ),
    );
  }

  test('a signal trades at the next open, with both fees', () {
    final result = run([
      (50, 90),
      (100, 110),
      (120, 130),
      (200, 210),
    ], Script({0: Signal.buy, 2: Signal.sell}));
    final trade = result.strategy.trades.single;
    expect(trade.entryPrice, 100); // not the 90 that gave the signal
    expect(trade.exitPrice, 200);
    // 1001 buys 10 coins (fee 1); selling at 200 gives 2000 - 2 = 1998.
    expect(trade.profit, closeTo(997, 1e-9));
    expect(result.strategy.equity.last, closeTo(1998, 1e-9));
    expect(result.strategy.totalReturn, closeTo(997 / 1001 * 100, 1e-9));
    expect(result.strategy.winRate, 100);
  });

  test('an open position is sold at the last close', () {
    final result = run([(100, 100), (100, 150)], Script({0: Signal.buy}));
    expect(result.strategy.trades.single.exitPrice, 150);
    expect(result.strategy.equity.last, closeTo(1500 - 1.5, 1e-9));
  });

  test('max drawdown is the biggest fall from a high', () {
    final result = run([
      (100, 100),
      (100, 200),
      (200, 100),
      (100, 300),
    ], Script({0: Signal.buy}));
    // Account: 1000, 2000, 1000, then up. From 2000 to 1000 is 50%.
    expect(result.strategy.maxDrawdown, closeTo(50, 1e-9));
  });

  test('win rate counts winners among the trades', () {
    final result = run([
      (100, 100),
      (100, 100),
      (200, 200),
      (200, 200),
      (100, 100),
    ], Script({0: Signal.buy, 1: Signal.sell, 2: Signal.buy, 3: Signal.sell}));
    expect(result.strategy.trades.length, 2);
    expect(result.strategy.winRate, 50);
  });

  test('no signals means no trades and an unchanged balance', () {
    final result = run([(100, 100), (100, 50)], Script({}));
    expect(result.strategy.trades, isEmpty);
    expect(result.strategy.winRate, 0);
    expect(result.strategy.totalReturn, 0);
    expect(result.strategy.maxDrawdown, 0);
  });

  test('buy and hold starts on the first day of the range', () {
    final result = run(
      [(10, 10), (100, 100), (100, 200)],
      Script({}),
      startIndex: 1,
    );
    expect(result.times.length, 2);
    expect(result.buyAndHold.trades.single.entryPrice, 100);
    expect(result.buyAndHold.equity.last, closeTo(1998, 1e-9));
  });

  test('an empty range is rejected', () {
    expect(() => run([(1, 1)], Script({}), startIndex: 1), throwsArgumentError);
  });

  test('the same result comes back from another isolate', () async {
    final result = await compute(
      runBacktest,
      BacktestRequest(
        candles: candles([(100, 100), (100, 200)]),
        strategy: BuyAndHoldStrategy(),
        startBalance: 1001,
        startIndex: 1,
      ),
    );
    expect(result.strategy.equity.single, closeTo(1998, 1e-9));
  });
}
