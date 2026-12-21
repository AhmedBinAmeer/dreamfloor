import '../models/candle.dart';
import 'strategy.dart';

/// Compares a fast and a slow Simple Moving Average (SMA) of closing prices.
/// Buys when the fast one crosses above the slow one, sells when it crosses
/// below.
class SmaCrossoverStrategy extends Strategy {
  SmaCrossoverStrategy({this.fast = 10, this.slow = 30});

  final int fast;
  final int slow;

  @override
  int get warmup => slow;

  /// Average of the [length] closes that end at index [end].
  double _average(List<Candle> candles, int end, int length) {
    var sum = 0.0;
    for (var i = end - length + 1; i <= end; i++) {
      sum += candles[i].close;
    }
    return sum / length;
  }

  @override
  List<Signal> signals(List<Candle> candles) {
    final result = List.filled(candles.length, Signal.hold);
    // Starts at "slow" so that the previous candle has a slow average too.
    for (var i = slow; i < candles.length; i++) {
      final fastBefore = _average(candles, i - 1, fast);
      final slowBefore = _average(candles, i - 1, slow);
      final fastNow = _average(candles, i, fast);
      final slowNow = _average(candles, i, slow);

      if (fastBefore <= slowBefore && fastNow > slowNow) {
        result[i] = Signal.buy; // crossed upwards
      } else if (fastBefore >= slowBefore && fastNow < slowNow) {
        result[i] = Signal.sell; // crossed downwards
      }
    }
    return result;
  }
}
