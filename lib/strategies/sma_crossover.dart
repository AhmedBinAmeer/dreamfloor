import '../models/candle.dart';
import 'indicators.dart';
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

  @override
  Map<String, List<double?>> priceLines(List<Candle> candles) {
    final closes = [for (final c in candles) c.close];
    return {'SMA $fast': sma(closes, fast), 'SMA $slow': sma(closes, slow)};
  }

  @override
  List<Signal> signals(List<Candle> candles) {
    final lines = priceLines(candles).values.toList();
    return crossSignals(lines[0], lines[1]);
  }
}
