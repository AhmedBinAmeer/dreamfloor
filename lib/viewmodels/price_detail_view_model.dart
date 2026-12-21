import 'package:flutter/foundation.dart';

import '../models/candle.dart';
import '../models/ticker.dart';
import '../repositories/market_repository.dart';

/// State for the price detail screen of one coin.
class PriceDetailViewModel extends ChangeNotifier {
  PriceDetailViewModel(this._repository, this.symbol, {this.onFreshPrices});

  final MarketRepository _repository;
  final String symbol;
  final void Function(Map<String, double> prices)? onFreshPrices;

  Ticker? _ticker;
  List<Candle> _candles = [];
  bool _isLoading = false;
  String? _error;
  bool _isDisposed = false;

  Ticker? get ticker => _ticker;
  List<Candle> get candles => _candles;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Offline-first: show the saved data while the new data loads.
      if (_ticker == null) await _loadCached();

      // Start both requests first, then wait, so they run together.
      final ticker = _repository.fetchTicker(symbol);
      final candles = _repository.fetchCandles(symbol);
      final results = await Future.wait<Object>([ticker, candles]);
      _ticker = results[0] as Ticker;
      _candles = results[1] as List<Candle>;
      onFreshPrices?.call({symbol: _ticker!.price});
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    // The user may have pressed back while we were still waiting.
    if (!_isDisposed) notifyListeners();
  }

  Future<void> _loadCached() async {
    for (final saved in await _repository.cachedWatchlist()) {
      if (saved.symbol == symbol) _ticker = saved;
    }
    _candles = await _repository.cachedCandles(symbol);
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
