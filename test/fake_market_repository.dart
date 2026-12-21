import 'package:dreamfloor/models/candle.dart';
import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/repositories/market_repository.dart';
import 'package:dreamfloor/services/api_client.dart';

/// Stands in for the real repository and returns made-up prices.
class FakeMarketRepository implements MarketRepository {
  bool fail = false; // set to true to act as if there is no internet

  @override
  Future<Ticker> fetchTicker(String symbol) async {
    if (fail) throw ApiException('No connection');
    return Ticker(
      symbol: symbol,
      price: 100,
      changePercent: 1.5,
      high: 110,
      low: 90,
      volume: 1000,
    );
  }

  @override
  Future<List<Ticker>> fetchWatchlist() {
    return Future.wait(MarketRepository.watchlist.map(fetchTicker));
  }

  @override
  Future<List<Candle>> fetchCandles(
    String symbol, {
    String interval = '1h',
    int limit = 24,
  }) async {
    return [
      Candle(
        openTime: DateTime(2026, 1, 1),
        open: 95,
        high: 105,
        low: 94,
        close: 100,
        volume: 10,
      ),
    ];
  }
}
