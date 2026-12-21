import 'dart:async';

import 'package:dreamfloor/models/candle.dart';
import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/repositories/market_repository.dart';
import 'package:dreamfloor/services/api_client.dart';
import 'package:dreamfloor/services/connectivity_service.dart';

/// Stands in for the real repository and returns made-up prices.
class FakeMarketRepository implements MarketRepository {
  bool fail = false; // set to true to act as if there is no internet
  List<Ticker> cached = []; // what an earlier launch would have saved

  @override
  Future<List<Ticker>> cachedWatchlist() async => cached;

  @override
  Future<List<Candle>> cachedCandles(
    String symbol, {
    String interval = '1h',
    int limit = 24,
  }) async => [];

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

/// Stands in for the phone's network state.
class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({this.online = true});

  bool online;
  final _changes = StreamController<bool>.broadcast();

  /// Acts like the user turning the network on or off.
  void change(bool value) {
    online = value;
    _changes.add(value);
  }

  @override
  Future<bool> isOnline() async => online;

  @override
  Stream<bool> get onlineChanges => _changes.stream;
}
