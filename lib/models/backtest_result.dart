/// What a backtest produces. Plain data, so screens can show it without
/// knowing anything about the engine.
library;

/// A buy and the sell that closed it.
class BacktestTrade {
  const BacktestTrade({
    required this.entryTime,
    required this.entryPrice,
    required this.exitTime,
    required this.exitPrice,
    required this.profit,
    required this.profitPercent,
  });

  final DateTime entryTime;
  final double entryPrice;
  final DateTime exitTime;
  final double exitPrice;
  final double profit; // USDT, after both fees
  final double profitPercent;
}

/// What one run through the candles produced.
class BacktestRun {
  const BacktestRun({
    required this.equity,
    required this.trades,
    required this.totalReturn,
    required this.maxDrawdown,
  });

  final List<double> equity; // account value after each candle
  final List<BacktestTrade> trades;
  final double totalReturn; // %
  final double maxDrawdown; // %, biggest fall from a previous high

  /// Share of trades that made money, in %.
  double get winRate => trades.isEmpty
      ? 0
      : trades.where((t) => t.profit > 0).length / trades.length * 100;
}

class BacktestResult {
  const BacktestResult({
    required this.times,
    required this.startBalance,
    required this.strategy,
    required this.buyAndHold,
    this.title = '',
  });

  final String title; // what was tested, e.g. "My SMA on BTCUSDT (1h)"

  BacktestResult named(String title) => BacktestResult(
    times: times,
    startBalance: startBalance,
    strategy: strategy,
    buyAndHold: buyAndHold,
    title: title,
  );

  final List<DateTime> times; // one per equity value
  final double startBalance;
  final BacktestRun strategy;
  final BacktestRun buyAndHold;
}
