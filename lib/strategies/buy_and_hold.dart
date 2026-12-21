import '../models/candle.dart';
import 'strategy.dart';

/// Buys at the start and never sells: the baseline others are compared with.
class BuyAndHoldStrategy extends Strategy {
  @override
  int get warmup => 0;

  // "Buy" every time; the engine only buys while it holds no coins.
  @override
  List<Signal> signals(List<Candle> candles) =>
      List.filled(candles.length, Signal.buy);
}
