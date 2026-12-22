import 'package:dreamfloor/models/candle.dart';
import 'package:dreamfloor/strategies/bollinger.dart';
import 'package:dreamfloor/strategies/buy_and_hold.dart';
import 'package:dreamfloor/strategies/ema_crossover.dart';
import 'package:dreamfloor/strategies/indicators.dart';
import 'package:dreamfloor/strategies/macd.dart';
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

  test('SMA and EMA match hand calculations', () {
    expect(sma([1, 2, 3, 4], 2), [null, 1.5, 2.5, 3.5]);
    // Starts at the average of 1,2,3 = 2; then moves half way to 6, then 8.
    expect(ema([1, 2, 3, 6, 8], 3), [null, null, 2, 4, 6]);
    expect(ema([1, 2], 3), [null, null]);
  });

  test('EMA crossover buys on the upward cross and sells on the downward', () {
    final strategy = EmaCrossoverStrategy(fast: 2, slow: 4);
    final signals = strategy.signals(
      closing([10, 9, 8, 7, 6, 9, 13, 14, 8, 4]),
    );
    expect(signals.where((s) => s != Signal.hold), [Signal.buy, Signal.sell]);
  });

  test('MACD waits for its signal line, then follows the crosses', () {
    final strategy = MacdStrategy(fast: 2, slow: 4, signal: 3);
    final prices = closing([20, 19, 18, 17, 16, 15, 14, 18, 24, 26, 18, 10]);
    final lines = strategy.panelLines(prices);
    expect(lines['MACD']!.indexWhere((v) => v != null), 3); // slow - 1
    expect(lines['Signal']!.indexWhere((v) => v != null), 5);
    final signals = strategy.signals(prices);
    expect(signals.indexOf(Signal.buy), 7); // the first rise
    expect(signals.indexOf(Signal.sell), greaterThan(7));
  });

  test('Bollinger bands buy below the lower band and sell above the upper', () {
    final strategy = BollingerBandsStrategy(period: 5, deviations: 1);
    final drop = closing([10, 11, 10, 11, 5]);
    expect(strategy.signals(drop).last, Signal.buy);
    final jump = closing([10, 11, 10, 11, 16]);
    expect(strategy.signals(jump).last, Signal.sell);
    // Flat prices: the bands sit on the price, so nothing happens.
    expect(
      strategy.signals(closing([5, 5, 5, 5, 5])),
      everyElement(Signal.hold),
    );
    // Values 2,4,4,4,5,5,7,9 have a standard deviation of exactly 2.
    expect(standardDeviation([2, 4, 4, 4, 5, 5, 7, 9], 8).last, 2);
  });

  test('a signal never changes when later candles arrive', () {
    final prices = closing([
      for (var i = 0; i < 120; i++) 100 + (i % 17) * 3 - (i % 5) * 4,
    ]);
    for (final type in StrategyFactory.types.keys) {
      final strategy = StrategyFactory.create(type, {});
      expect(
        strategy.signals(prices).take(80),
        strategy.signals(prices.sublist(0, 80)),
        reason: type,
      );
    }
  });

  test('the factory builds the new strategies', () {
    expect(
      StrategyFactory.create('emaCrossover', {}),
      isA<EmaCrossoverStrategy>(),
    );
    expect(StrategyFactory.create('macd', {}), isA<MacdStrategy>());
    expect(
      StrategyFactory.create('bollinger', {}),
      isA<BollingerBandsStrategy>(),
    );
    expect(StrategyFactory.validate('macd', {'fast': 26}), isNotNull);
  });
}
