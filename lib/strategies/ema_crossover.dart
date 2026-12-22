import '../models/candle.dart';
import 'indicators.dart';
import 'strategy.dart';

/// The same crossover idea as SMA, with Exponential Moving Averages, which
/// react sooner to a change in price.
class EmaCrossoverStrategy extends Strategy {
  EmaCrossoverStrategy({this.fast = 12, this.slow = 26});

  final int fast;
  final int slow;

  // An EMA remembers its start, so give it time to settle.
  @override
  int get warmup => slow * 4;

  @override
  Map<String, List<double?>> priceLines(List<Candle> candles) {
    final closes = [for (final c in candles) c.close];
    return {'EMA $fast': ema(closes, fast), 'EMA $slow': ema(closes, slow)};
  }

  @override
  List<Signal> signals(List<Candle> candles) {
    final lines = priceLines(candles).values.toList();
    return crossSignals(lines[0], lines[1]);
  }
}
