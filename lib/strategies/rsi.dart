import '../models/candle.dart';
import 'strategy.dart';

/// Relative Strength Index (RSI): a number from 0 to 100 comparing recent
/// rises with recent falls. Buys when it is low ("oversold") and sells when
/// it is high ("overbought").
class RsiStrategy extends Strategy {
  RsiStrategy({this.period = 14, this.oversold = 30, this.overbought = 70});

  final int period;
  final int oversold;
  final int overbought;

  // The averages are smoothed, so more history makes the value steadier.
  @override
  int get warmup => period * 5;

  /// The RSI after each candle; null until there are [period] changes.
  List<double?> values(List<Candle> candles) {
    final result = List<double?>.filled(candles.length, null);
    var gain = 0.0; // average rise
    var loss = 0.0; // average fall

    for (var i = 1; i < candles.length; i++) {
      final change = candles[i].close - candles[i - 1].close;
      final up = change > 0 ? change : 0.0;
      final down = change < 0 ? -change : 0.0;

      if (i <= period) {
        // The first average is a plain average of the first changes.
        gain += up / period;
        loss += down / period;
      } else {
        // After that, Wilder's smoothing: mostly old value, a bit of new.
        gain = (gain * (period - 1) + up) / period;
        loss = (loss * (period - 1) + down) / period;
      }
      if (i < period) continue;

      if (loss == 0) {
        result[i] = gain == 0 ? 50 : 100; // no falls at all
      } else {
        result[i] = 100 - 100 / (1 + gain / loss);
      }
    }
    return result;
  }

  @override
  Map<String, List<double?>> panelLines(List<Candle> candles) => {
    'RSI $period': values(candles),
  };

  @override
  List<Signal> signals(List<Candle> candles) {
    return [
      for (final rsi in values(candles))
        if (rsi == null)
          Signal.hold
        else if (rsi < oversold)
          Signal.buy
        else if (rsi > overbought)
          Signal.sell
        else
          Signal.hold,
    ];
  }
}
