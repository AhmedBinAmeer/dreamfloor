import '../adapters/binance_candle_adapter.dart';
import '../models/candle.dart';
import '../models/strategy_config.dart';
import '../services/api_client.dart';
import '../services/database_helper.dart';
import 'cloud_sync.dart';

/// Saved strategies and historical candles.
class BacktestRepository {
  BacktestRepository(this._api, this._db, {this.cloud});

  final CloudSync? cloud; // null means keep strategies on this phone only

  final ApiClient _api;
  final DatabaseHelper _db;
  final _adapter = BinanceCandleAdapter();

  static const pageSize = 1000; // the most Binance sends at once

  Future<List<StrategyConfig>> loadStrategies() => _db.fetchStrategies();

  /// Inserts a new strategy, or updates one that already has an id.
  Future<void> saveStrategy(StrategyConfig strategy) async {
    var id = strategy.id;
    if (id == null) {
      id = await _db.insertStrategy(strategy);
    } else {
      await _db.updateStrategy(strategy);
    }
    final saved = await _find(id);
    if (saved != null) await cloud?.strategySaved(saved);
  }

  Future<void> deleteStrategy(int id) async {
    final strategy = await _find(id); // look it up before it is gone
    await _db.deleteStrategy(id);
    if (strategy != null) await cloud?.strategyDeleted(strategy);
  }

  Future<StrategyConfig?> _find(int id) async {
    final all = await _db.fetchStrategies();
    return all.where((s) => s.id == id).firstOrNull;
  }

  /// Finished candles from [from] up to [to], oldest first. Downloads them in
  /// pages; without internet it uses the cache if that covers the whole range.
  Future<List<Candle>> history(
    String symbol,
    String interval,
    Duration length,
    DateTime from,
    DateTime to,
  ) async {
    try {
      final candles = <Candle>[];
      var start = from.millisecondsSinceEpoch;
      final end = to.millisecondsSinceEpoch - 1;

      while (start <= end) {
        final rows = await _api.get('/api/v3/klines', {
          'symbol': symbol,
          'interval': interval,
          'startTime': '$start',
          'endTime': '$end',
          'limit': '$pageSize',
        });
        final page = _adapter.adaptAll(rows as List<dynamic>);
        candles.addAll(page);
        if (page.length < pageSize) break; // that was the last page
        start = page.last.openTime.millisecondsSinceEpoch + 1;
      }

      // The newest candle may still be changing, so leave it out.
      final now = DateTime.now();
      candles.removeWhere((c) => c.openTime.add(length).isAfter(now));
      await _db.insertCandles(symbol, interval, candles);
      return candles;
    } on ApiException catch (e) {
      final saved = await _db.fetchCandlesBetween(symbol, interval, from, to);
      if (_covers(saved, length, from, to)) return saved;
      // Keep the real reason (no internet, or an error from the market).
      throw ApiException(
        '${e.message} The saved candles do not cover this range.',
      );
    }
  }

  /// True if there are no holes from the start of the range to its end.
  bool _covers(
    List<Candle> candles,
    Duration length,
    DateTime from,
    DateTime to,
  ) {
    if (candles.isEmpty) return false;
    final now = DateTime.now();
    final end = to.isBefore(now) ? to : now;
    if (candles.first.openTime.difference(from) >= length) return false;
    if (end.difference(candles.last.openTime) > length * 2) return false;
    for (var i = 1; i < candles.length; i++) {
      if (candles[i].openTime.difference(candles[i - 1].openTime) != length) {
        return false;
      }
    }
    return true;
  }
}
