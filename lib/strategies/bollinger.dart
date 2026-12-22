import '../models/candle.dart';
import 'indicators.dart';
import 'strategy.dart';

/// Bollinger Bands: a moving average with a band above and below it, a number
/// of standard deviations away. Buys when the price closes below the lower
/// band (unusually cheap), sells when it closes above the upper one.
class BollingerBandsStrategy extends Strategy {
  BollingerBandsStrategy({this.period = 20, this.deviations = 2});

  final int period;
  final int deviations;

  @override
  int get warmup => period;

  @override
  Map<String, List<double?>> priceLines(List<Candle> candles) {
    final closes = [for (final c in candles) c.close];
    final middle = sma(closes, period);
    final spread = standardDeviation(closes, period);
    List<double?> band(int side) => [
      for (var i = 0; i < closes.length; i++)
        middle[i] == null ? null : middle[i]! + side * deviations * spread[i]!,
    ];
    return {
      'Upper band': band(1),
      'SMA $period': middle,
      'Lower band': band(-1),
    };
  }

  @override
  List<Signal> signals(List<Candle> candles) {
    final lines = priceLines(candles);
    final upper = lines['Upper band']!;
    final lower = lines['Lower band']!;
    return [
      for (var i = 0; i < candles.length; i++)
        if (lower[i] != null && candles[i].close < lower[i]!)
          Signal.buy
        else if (upper[i] != null && candles[i].close > upper[i]!)
          Signal.sell
        else
          Signal.hold,
    ];
  }
}
