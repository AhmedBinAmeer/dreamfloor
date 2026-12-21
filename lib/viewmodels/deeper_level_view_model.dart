import 'package:flutter/foundation.dart';

import '../engine/backtest_engine.dart';
import '../models/strategy_config.dart';
import '../repositories/backtest_repository.dart';
import '../repositories/market_repository.dart';
import '../strategies/strategy_factory.dart';
import 'price_detail_view_model.dart';

/// Runs a backtest. In the app this is compute(); tests pass a plain function.
typedef BacktestRunner = Future<BacktestResult> Function(
  BacktestRequest request,
);

// compute() runs the function in a separate isolate (another thread with its
// own memory), so a long backtest never freezes the screen.
Future<BacktestResult> _inIsolate(BacktestRequest request) =>
    compute(runBacktest, request);

/// The choices and progress of the Deeper Level tab.
class DeeperLevelViewModel extends ChangeNotifier {
  DeeperLevelViewModel(this._repository, {BacktestRunner? runner})
    : _runner = runner ?? _inIsolate;

  final BacktestRepository _repository;
  final BacktestRunner _runner;

  static const maxCandles = 10000;

  /// The choices offered by the screen's dropdowns.
  List<String> get symbols => MarketRepository.watchlist.toList();
  List<String> get intervals => PriceDetailViewModel.intervals.keys.toList();

  int? strategyId;
  String symbol = 'BTCUSDT';
  String interval = '1h';
  // Dates without a time of day; the last 90 days by default.
  DateTime to = startOfDay();
  DateTime from = startOfDay(daysAgo: 90);

  String? _status; // what it is doing now, or null when idle
  String? _error;

  String? get status => _status;
  String? get error => _error;
  bool get isRunning => _status != null;

  /// Call after changing a choice, so the screen redraws.
  void changed(void Function() change) {
    change();
    _error = null;
    notifyListeners();
  }

  /// Returns the result, or null and sets [error].
  Future<BacktestResult?> run(StrategyConfig config, double balance) async {
    if (isRunning) return null;
    final length = PriceDetailViewModel.intervals[interval]!;
    // The end date is included, so stop at the following midnight.
    final end = DateTime(to.year, to.month, to.day + 1);

    _error = _problem(length, end, balance);
    if (_error != null) {
      notifyListeners();
      return null;
    }

    BacktestResult? result;
    try {
      _setStatus('Downloading history...');
      final strategy = StrategyFactory.create(config.type, config.params);
      // Extra candles before the start let the indicators warm up.
      final candles = await _repository.history(
        symbol,
        interval,
        length,
        from.subtract(length * (strategy.warmup + 1)),
        end,
      );
      final startIndex = candles.indexWhere((c) => !c.openTime.isBefore(from));
      if (startIndex < 0) {
        _error = 'There are no candles in this range.';
      } else {
        _setStatus('Running the backtest...');
        final request = BacktestRequest(
          candles: candles,
          strategy: strategy,
          startBalance: balance,
          startIndex: startIndex,
        );
        // The choices are read before the await, so they match the run.
        final title = '${config.name} on $symbol ($interval)';
        result = (await _runner(request)).named(title);
      }
    } catch (e) {
      _error = e.toString();
    }
    _setStatus(null);
    return result;
  }

  String? _problem(Duration length, DateTime end, double balance) {
    if (!from.isBefore(end)) return 'The start date must be before the end.';
    if (!balance.isFinite || balance < 10) {
      return 'The starting balance must be at least 10 USDT.';
    }
    if (end.difference(from).inMinutes / length.inMinutes > maxCandles) {
      return 'That is too many candles. Shorten the range or use 4h or 1d.';
    }
    return null;
  }

  void _setStatus(String? status) {
    _status = status;
    notifyListeners();
  }
}

/// Midnight at the start of today, or of an earlier day.
DateTime startOfDay({int daysAgo = 0}) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - daysAgo);
}
