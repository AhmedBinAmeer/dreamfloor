import 'package:flutter/foundation.dart';

import '../models/ticker.dart';
import '../repositories/market_repository.dart';

/// State for The Dream tab: the coin list, a loading flag and an error message.
class WatchlistViewModel extends ChangeNotifier {
  WatchlistViewModel(this._repository, {this.onFreshPrices});

  final MarketRepository _repository;

  // Told about new prices, so pending limit orders can be checked.
  final void Function(Map<String, double> prices)? onFreshPrices;

  List<Ticker> _tickers = [];
  bool _isLoading = false;
  String? _error;

  List<Ticker> get tickers => _tickers;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners(); // tells the screen to rebuild (show the spinner)

    try {
      // Offline-first: show the saved prices while the new ones load.
      if (_tickers.isEmpty) {
        _tickers = await _repository.cachedWatchlist();
        notifyListeners();
      }
      _tickers = await _repository.fetchWatchlist();
      onFreshPrices?.call({for (final t in _tickers) t.symbol: t.price});
    } catch (e) {
      _error = e.toString(); // any older prices stay on screen
    }

    _isLoading = false;
    notifyListeners();
  }
}
