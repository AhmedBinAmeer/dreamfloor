import 'package:flutter/foundation.dart';

import '../models/candle.dart';
import '../models/ticker.dart';
import '../repositories/market_repository.dart';
import 'live_price_view_model.dart';

/// State for the price detail screen of one coin.
class PriceDetailViewModel extends ChangeNotifier {
  PriceDetailViewModel(this._repository, this.symbol, {this.live}) {
    live?.addListener(_onLivePrice);
    live?.view(symbol); // stream this coin while its screen is open
  }

  final MarketRepository _repository;
  final String symbol;
  final LivePriceViewModel? live;

  /// The chart timeframes and how long one candle of each lasts.
  static const intervals = {
    '1h': Duration(hours: 1),
    '4h': Duration(hours: 4),
    '1d': Duration(days: 1),
  };

  Ticker? _ticker;
  List<Candle> _candles = [];
  String _interval = '1h';
  bool _isLoading = false;
  String? _error;
  bool _isDisposed = false;
  int _request = 0; // lets a slow, outdated reply be ignored
  bool _wasLive = false;
  bool _lostLive = false;

  /// The newest price known, live if there is one.
  Ticker? get ticker => live?.latest(symbol) ?? _ticker;
  List<Candle> get candles => _candles;
  String get interval => _interval;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> setInterval(String interval) async {
    if (interval == _interval) return;
    _interval = interval;
    _candles = [];
    await load();
  }

  Future<void> load() async {
    final request = ++_request;
    final interval = _interval;
    _isLoading = true;
    _error = null;
    _notify();

    try {
      // Offline-first: show the saved data while the new data loads.
      if (_ticker == null) {
        for (final saved in await _repository.cachedWatchlist({symbol})) {
          if (saved.symbol == symbol) _ticker = saved;
        }
      }
      final cached = await _repository.cachedCandles(
        symbol,
        interval: interval,
      );
      if (request != _request) return; // another timeframe was chosen
      _candles = cached;
      _notify();

      // Start both requests first, then wait, so they run together.
      final ticker = _repository.fetchTicker(symbol);
      final candles = _repository.fetchCandles(symbol, interval: interval);
      final results = await Future.wait<Object>([ticker, candles]);
      if (request != _request) return;
      _ticker = results[0] as Ticker;
      _candles = results[1] as List<Candle>;
      live?.addFetched([_ticker!]);
    } catch (e) {
      if (request != _request) return;
      _error = e.toString();
    }

    _isLoading = false;
    _notify();
  }

  /// Moves the newest candle with the live price.
  void _onLivePrice() {
    final isLive = live!.isRecent(symbol);
    if (_wasLive && !isLive) _lostLive = true;
    _wasLive = isLive;

    if (isLive && _lostLive) {
      // Back after being in the background or offline: the candles from
      // that time are missing, so fetch the chart again.
      _lostLive = false;
      load();
      return;
    }
    final price = live!.latest(symbol)?.price;
    if (isLive && price != null && _candles.isNotEmpty) {
      addPrice(price, DateTime.now());
    }
    _notify();
  }

  /// Puts a new price into the last candle, or starts the next candle if the
  /// last one's time is over.
  @visibleForTesting
  void addPrice(double price, DateTime now) {
    final last = _candles.last;
    final length = intervals[_interval]!;
    final periods =
        now.difference(last.openTime).inMilliseconds ~/ length.inMilliseconds;
    final isNew = periods > 0;
    final open = isNew ? price : last.open;

    final candle = Candle(
      openTime: isNew ? last.openTime.add(length * periods) : last.openTime,
      open: open,
      high: isNew || price > last.high ? price : last.high,
      low: isNew || price < last.low ? price : last.low,
      close: price,
      volume: isNew ? 0 : last.volume,
    );
    // A new list, so the chart notices the change.
    _candles = [
      ..._candles.sublist(0, _candles.length - (isNew ? 0 : 1)),
      candle,
    ];
  }

  // The user may have pressed back while we were still waiting.
  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    live?.removeListener(_onLivePrice);
    live?.view(null);
    super.dispose();
  }
}
