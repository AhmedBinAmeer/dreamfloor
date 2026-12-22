/// Replays historical candles and trades them with a strategy.
/// Pure Dart, so it can run in another isolate and be unit tested.
library;

import 'dart:math';

import '../models/backtest_result.dart';
import '../models/candle.dart';
import '../strategies/buy_and_hold.dart';
import '../strategies/strategy.dart';
import 'trading_engine.dart';

export '../models/backtest_result.dart';

/// Everything a backtest needs, in one object (compute() passes only one).
class BacktestRequest {
  const BacktestRequest({
    required this.candles,
    required this.strategy,
    required this.startBalance,
    this.startIndex = 0,
    this.compare = const {},
  });

  final List<Candle> candles; // oldest first, including warm-up candles
  final Strategy strategy;
  final double startBalance;
  final int startIndex; // first candle of the chosen date range
  final Map<String, Strategy> compare; // more strategies to run, by name
}

class BacktestEngine {
  final _trading = TradingEngine(); // same 0.1% fee as paper trading

  BacktestResult run(BacktestRequest request) {
    final candles = request.candles;
    if (request.startIndex >= candles.length) {
      throw ArgumentError('There are no candles in the chosen range.');
    }
    return BacktestResult(
      times: [
        for (var i = request.startIndex; i < candles.length; i++)
          candles[i].openTime,
      ],
      startBalance: request.startBalance,
      strategy: simulate(request, request.strategy),
      buyAndHold: simulate(request, BuyAndHoldStrategy()),
      comparisons: {
        for (final other in request.compare.entries)
          other.key: simulate(request, other.value),
      },
      closes: [
        for (var i = request.startIndex; i < candles.length; i++)
          candles[i].close,
      ],
      // Calculated on all candles, then cut to the chosen range, so the
      // lines are already warmed up at the start.
      priceLines: _fromStart(request, request.strategy.priceLines(candles)),
      panelLines: _fromStart(request, request.strategy.panelLines(candles)),
    );
  }

  Map<String, List<double?>> _fromStart(
    BacktestRequest request,
    Map<String, List<double?>> lines,
  ) => {
    for (final line in lines.entries)
      line.key: line.value.sublist(request.startIndex),
  };

  /// Trades one strategy through the candles.
  BacktestRun simulate(BacktestRequest request, Strategy strategy) {
    final candles = request.candles;
    final signals = strategy.signals(candles);

    var cash = request.startBalance;
    var coins = 0.0;
    var spent = 0.0; // cash used by the open trade
    Candle? entry; // the candle where the open trade bought

    final equity = <double>[];
    final trades = <BacktestTrade>[];

    void sell(Candle candle, double price) {
      final proceeds = _trading.sellProceeds(coins, price);
      trades.add(
        BacktestTrade(
          entryTime: entry!.openTime,
          entryPrice: entry.open,
          exitTime: candle.openTime,
          exitPrice: price,
          profit: proceeds - spent,
          profitPercent: (proceeds - spent) / spent * 100,
        ),
      );
      cash = proceeds;
      coins = 0;
    }

    for (var i = request.startIndex; i < candles.length; i++) {
      final candle = candles[i];
      // No look-ahead: the signal from the previous candle's close is acted
      // on at this candle's opening price.
      final signal = i == 0 ? Signal.hold : signals[i - 1];

      if (signal == Signal.buy && coins == 0) {
        spent = cash;
        coins = _trading.buyQuantity(cash, candle.open); // all in, fee paid
        entry = candle;
        cash = 0;
      } else if (signal == Signal.sell && coins > 0) {
        sell(candle, candle.open);
      }
      equity.add(cash + coins * candle.close);
    }

    // Close a position that is still open, so its result (and fee) counts.
    if (coins > 0) {
      sell(candles.last, candles.last.close);
      equity.last = cash;
    }

    var peak = request.startBalance;
    var drawdown = 0.0;
    for (final value in equity) {
      if (value > peak) peak = value;
      final fall = (peak - value) / peak * 100;
      if (fall > drawdown) drawdown = fall;
    }

    return BacktestRun(
      equity: equity,
      trades: trades,
      totalReturn: (equity.last / request.startBalance - 1) * 100,
      maxDrawdown: drawdown,
      sharpe: _sharpe(request, equity),
    );
  }

  /// Mean return per candle divided by its standard deviation, multiplied by
  /// the square root of the candles in a year. Risk-free rate taken as 0.
  double _sharpe(BacktestRequest request, List<double> equity) {
    final candles = request.candles;
    if (equity.length < 2) return 0;
    final returns = <double>[];
    var before = request.startBalance;
    for (final value in equity) {
      returns.add(value / before - 1);
      before = value;
    }
    final mean = returns.reduce((a, b) => a + b) / returns.length;
    final variance =
        returns.map((r) => (r - mean) * (r - mean)).reduce((a, b) => a + b) /
        (returns.length - 1);
    if (variance == 0) return 0;
    final step = candles[1].openTime.difference(candles[0].openTime);
    final perYear = const Duration(days: 365).inMinutes / step.inMinutes;
    return mean / sqrt(variance) * sqrt(perYear);
  }
}

/// A top-level function, which compute() needs to start it in an isolate.
BacktestResult runBacktest(BacktestRequest request) =>
    BacktestEngine().run(request);
