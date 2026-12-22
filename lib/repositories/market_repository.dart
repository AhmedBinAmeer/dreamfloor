import '../adapters/binance_candle_adapter.dart';
import '../models/candle.dart';
import '../models/ticker.dart';
import '../services/api_client.dart';
import '../services/database_helper.dart';

/// The one place the app gets market data from. ViewModels ask the repository
/// and do not know about URLs, JSON or SQL.
/// Offline-first: everything fetched is also saved in SQLite.
class MarketRepository {
  MarketRepository(this._api, this._db);

  final ApiClient _api;
  final DatabaseHelper _db;
  final _adapter = BinanceCandleAdapter();

  /// A Set cannot hold the same symbol twice.
  static const Set<String> watchlist = {
    'BTCUSDT',
    'ETHUSDT',
    'BNBUSDT',
    'SOLUSDT',
    'XRPUSDT',
  };

  Future<Ticker> fetchTicker(String symbol) async {
    final json = await _api.get('/api/v3/ticker/24hr', {'symbol': symbol});
    final ticker = Ticker.fromJson(json as Map<String, dynamic>);
    await _db.insertTicker(ticker); // remember it for offline use
    return ticker;
  }

  /// Future.wait runs the five requests at the same time, not one by one.
  Future<List<Ticker>> fetchWatchlist() {
    return Future.wait(watchlist.map(fetchTicker));
  }

  /// The most recent candles, oldest first.
  Future<List<Candle>> fetchCandles(
    String symbol, {
    String interval = '1h',
    int limit = 100,
  }) async {
    final rows = await _api.get('/api/v3/klines', {
      'symbol': symbol,
      'interval': interval,
      'limit': '$limit',
    });
    final candles = _adapter.adaptAll(rows as List<dynamic>);
    await _db.insertCandles(symbol, interval, candles);
    return candles;
  }

  /// The last 24 hourly closing prices, for a watchlist card.
  Future<List<double>> fetchSparkline(String symbol) async {
    final candles = await fetchCandles(symbol, limit: 24);
    return [for (final candle in candles) candle.close];
  }

  Future<List<double>> cachedSparkline(String symbol) async {
    final candles = await cachedCandles(symbol, limit: 24);
    return [for (final candle in candles) candle.close];
  }

  /// Saves a live price, so it is there when the app is next offline.
  Future<void> saveTicker(Ticker ticker) => _db.insertTicker(ticker);

  /// The last saved prices, in watchlist order. Empty on a first launch.
  Future<List<Ticker>> cachedWatchlist() async {
    // A Map lets us look a saved ticker up by its symbol.
    final saved = {
      for (final ticker in await _db.fetchTickers()) ticker.symbol: ticker,
    };
    return [
      for (final symbol in watchlist)
        if (saved.containsKey(symbol)) saved[symbol]!,
    ];
  }

  Future<List<Candle>> cachedCandles(
    String symbol, {
    String interval = '1h',
    int limit = 100,
  }) {
    return _db.fetchCandles(symbol, interval, limit: limit);
  }
}
