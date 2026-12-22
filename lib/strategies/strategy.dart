import '../models/candle.dart';

/// What a strategy wants to do after seeing a candle.
enum Signal { buy, sell, hold }

/// Abstraction: every strategy answers the same question, "given these
/// candles, what would you do after each one?". The backtest engine only
/// knows this class, so it works with any subclass (polymorphism).
abstract class Strategy {
  /// How many earlier candles it needs before its signals mean something.
  int get warmup;

  /// One signal per candle. Signal i may only use candles 0 to i, because a
  /// real trader cannot see the future.
  List<Signal> signals(List<Candle> candles);

  /// Indicator lines drawn over the price, by name. Most strategies override
  /// this or [panelLines]; by default there is nothing to draw.
  Map<String, List<double?>> priceLines(List<Candle> candles) => const {};

  /// Lines with their own scale (such as RSI), drawn in a panel below.
  Map<String, List<double?>> panelLines(List<Candle> candles) => const {};
}
