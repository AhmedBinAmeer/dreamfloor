import 'package:dreamfloor/models/candle.dart';
import 'package:dreamfloor/strategies/buy_and_hold.dart';
import 'package:dreamfloor/strategies/rsi.dart';
import 'package:dreamfloor/strategies/sma_crossover.dart';
import 'package:dreamfloor/strategies/strategy.dart';
import 'package:dreamfloor/strategies/strategy_factory.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hourly candles with the given closing prices.
List<Candle> closing(List<double> closes) => [
  for (var i = 0; i < closes.length; i++)
    Candle(
      openTime: DateTime(2026).add(Duration(hours: i)),
      open: closes[i],
      high: closes[i],
      low: closes[i],
      close: closes[i],
      volume: 1,
    ),
];

void main() {
  test('SMA crossover buys on the upward cross and sells on the downward', () {
    final strategy = SmaCrossoverStrategy(fast: 2, slow: 3);
    // Falls, turns up, then turns down again.
    final signals = strategy.signals(closing([10, 9, 8, 7, 9, 12, 8, 5]));
    expect(signals.indexOf(Signal.buy), 5); // at 4 they are only equal
    expect(signals.indexOf(Signal.sell), 7);
    expect(signals.where((s) => s != Signal.hold).length, 2);
  });

  test('SMA crossover says nothing until it has enough candles', () {
    final strategy = SmaCrossoverStrategy(fast: 2, slow: 5);
    final signals = strategy.signals(closing([1, 2, 3, 4, 5]));
    expect(signals, everyElement(Signal.hold));
  });

  test('RSI is 100 when prices only rise and 0 when they only fall', () {
    final strategy = RsiStrategy(period: 3);
    expect(strategy.values(closing([1, 2, 3, 4])).last, 100);
    expect(strategy.values(closing([4, 3, 2, 1])).last, 0);
    expect(strategy.values(closing([5, 5, 5, 5])).last, 50);
    expect(strategy.values(closing([1, 2, 3])), everyElement(isNull));
  });

  test('RSI matches a hand calculation', () {
    final values = RsiStrategy(period: 2).values(closing([10, 12, 11, 14]));
    // First averages: gain (2+0)/2 = 1, loss (0+1)/2 = 0.5.
    expect(values[2], closeTo(100 - 100 / (1 + 1 / 0.5), 1e-9));
    // Then gain (1+3)/2 = 2, loss (0.5+0)/2 = 0.25.
    expect(values[3], closeTo(100 - 100 / (1 + 2 / 0.25), 1e-9));
  });

  test('RSI buys when oversold and sells when overbought', () {
    final strategy = RsiStrategy(period: 3, oversold: 30, overbought: 70);
    expect(strategy.signals(closing([4, 3, 2, 1])).last, Signal.buy);
    expect(strategy.signals(closing([1, 2, 3, 4])).last, Signal.sell);
  });

  test('buy and hold always says buy', () {
    final signals = BuyAndHoldStrategy().signals(closing([1, 2, 3]));
    expect(signals, everyElement(Signal.buy));
  });

  test('the factory builds each subclass with its settings', () {
    final sma = StrategyFactory.create('smaCrossover', {'fast': 5});
    expect(sma, isA<SmaCrossoverStrategy>());
    expect((sma as SmaCrossoverStrategy).fast, 5);
    expect(sma.slow, 30); // the default

    final rsi = StrategyFactory.create('rsi', {'period': 7});
    expect((rsi as RsiStrategy).period, 7);
    expect(StrategyFactory.create('buyAndHold', {}), isA<BuyAndHoldStrategy>());
  });

  test('the factory rejects unknown types and contradictory settings', () {
    expect(() => StrategyFactory.create('magic', {}), throwsArgumentError);
    expect(
      () => StrategyFactory.create('smaCrossover', {'fast': 30, 'slow': 30}),
      throwsArgumentError,
    );
    expect(
      StrategyFactory.validate('rsi', {'oversold': 60, 'overbought': 50}),
      isNotNull,
    );
  });
}
