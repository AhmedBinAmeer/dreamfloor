import '../adapters/binance_candle_adapter.dart';
import '../models/candle.dart';
import '../models/ticker.dart';
import '../services/api_client.dart';

/// The one place the app gets market data from. ViewModels ask the repository
/// and do not know about URLs or JSON.
class MarketRepository {
  MarketRepository(this._api);

  final ApiClient _api;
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
    return Ticker.fromJson(json as Map<String, dynamic>);
  }

  /// Future.wait runs the five requests at the same time, not one by one.
  Future<List<Ticker>> fetchWatchlist() {
    return Future.wait(watchlist.map(fetchTicker));
  }

  /// The most recent candles, oldest first.
  Future<List<Candle>> fetchCandles(
    String symbol, {
    String interval = '1h',
    int limit = 24,
  }) async {
    final rows = await _api.get('/api/v3/klines', {
      'symbol': symbol,
      'interval': interval,
      'limit': '$limit',
    });
    return _adapter.adaptAll(rows as List<dynamic>);
  }
}
