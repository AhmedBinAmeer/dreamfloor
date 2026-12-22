import '../models/candle.dart';
import 'indicators.dart';
import 'strategy.dart';

/// Moving Average Convergence Divergence. The MACD line is a fast EMA minus a
/// slow EMA; the signal line is an EMA of the MACD line. Buys when the MACD
/// line crosses above the signal line, sells when it crosses below.
class MacdStrategy extends Strategy {
  MacdStrategy({this.fast = 12, this.slow = 26, this.signal = 9});

  final int fast;
  final int slow;
  final int signal;

  @override
  int get warmup => (slow + signal) * 4;

  @override
  Map<String, List<double?>> panelLines(List<Candle> candles) {
    final closes = [for (final c in candles) c.close];
    final quick = ema(closes, fast);
    final steady = ema(closes, slow);
    final macd = <double?>[
      for (var i = 0; i < closes.length; i++)
        quick[i] == null || steady[i] == null ? null : quick[i]! - steady[i]!,
    ];

    // The signal line averages only the part of the MACD line that exists.
    final known = [for (final value in macd) ?value];
    final averaged = ema(known, signal);
    final missing = macd.length - known.length;
    return {
      'MACD': macd,
      'Signal': [...List<double?>.filled(missing, null), ...averaged],
    };
  }

  @override
  List<Signal> signals(List<Candle> candles) {
    final lines = panelLines(candles);
    return crossSignals(lines['MACD']!, lines['Signal']!);
  }
}
