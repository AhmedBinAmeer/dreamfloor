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

  /// Future.wait runs the requests at the same time, not one by one.
  /// [extra] are the user's other favourites. One of those failing (a coin
  /// can be taken off the market) only leaves that coin out.
  Future<List<Ticker>> fetchWatchlist([Set<String> extra = const {}]) async {
    final extras = Future.wait(
      extra.difference(watchlist).map((symbol) async {
        try {
          return await fetchTicker(symbol);
        } on ApiException {
          return null;
        }
      }),
    );
    final main = await Future.wait(watchlist.map(fetchTicker));
    return [...main, ...(await extras).nonNulls];
  }

  /// Every coin that can be bought with USDT, e.g. BTCUSDT.
  Future<List<String>> fetchCoins() async {
    final json = await _api.get('/api/v3/exchangeInfo', {
      'symbolStatus': 'TRADING',
      'permissions': 'SPOT',
      'showPermissionSets': 'false',
    });
    final symbols = <String>[
      for (final item in (json as Map<String, dynamic>)['symbols'] as List)
        if (item['quoteAsset'] == 'USDT') item['symbol'] as String,
    ]..sort();
    await _db.replaceCoins(symbols);
    return symbols;
  }

  Future<List<String>> cachedCoins() => _db.fetchCoins();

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
  Future<List<Ticker>> cachedWatchlist([Set<String> extra = const {}]) async {
    // A Map lets us look a saved ticker up by its symbol.
    final saved = {
      for (final ticker in await _db.fetchTickers()) ticker.symbol: ticker,
    };
    return [
      for (final symbol in {...watchlist, ...extra})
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
