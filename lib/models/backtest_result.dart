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
    this.sharpe = 0,
  });

  final List<double> equity; // account value after each candle
  final List<BacktestTrade> trades;
  final double totalReturn; // %
  final double maxDrawdown; // %, biggest fall from a previous high

  /// Sharpe ratio: average return for each unit of up-and-down movement,
  /// scaled to a year. Higher means a smoother way to the same gain.
  final double sharpe;

  /// Money won divided by money lost. Null if no trade lost.
  double? get profitFactor {
    var won = 0.0;
    var lost = 0.0;
    for (final trade in trades) {
      if (trade.profit > 0) {
        won += trade.profit;
      } else {
        lost -= trade.profit;
      }
    }
    return lost == 0 ? null : won / lost;
  }

  double get averageWin => _average(trades.where((t) => t.profit > 0));

  /// A negative number, or 0 if no trade lost.
  double get averageLoss => _average(trades.where((t) => t.profit < 0));

  double _average(Iterable<BacktestTrade> some) => some.isEmpty
      ? 0
      : some.map((t) => t.profit).reduce((a, b) => a + b) / some.length;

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
    this.name = 'Strategy',
    this.comparisons = const {},
    this.closes = const [],
    this.priceLines = const {},
    this.panelLines = const {},
  });

  final String title; // what was tested, e.g. "My SMA on BTCUSDT (1h)"

  final String name; // the main strategy's name, for legends
  final Map<String, BacktestRun> comparisons; // other strategies, by name
  final List<double> closes; // closing price of each candle
  final Map<String, List<double?>> priceLines; // indicators of the main one
  final Map<String, List<double?>> panelLines;

  BacktestResult named(String title, {String? name}) => BacktestResult(
    name: name ?? this.name,
    comparisons: comparisons,
    closes: closes,
    priceLines: priceLines,
    panelLines: panelLines,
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
