import 'package:flutter/foundation.dart';

import '../models/ticker.dart';
import '../repositories/market_repository.dart';

/// State for The Dream tab: the coin list, a loading flag and an error message.
class WatchlistViewModel extends ChangeNotifier {
  WatchlistViewModel(this._repository, {this.onFetched});

  final MarketRepository _repository;

  // Passes fetched prices on to the live price holder.
  final void Function(List<Ticker> tickers)? onFetched;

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
      onFetched?.call(_tickers);
    } catch (e) {
      _error = e.toString(); // any older prices stay on screen
    }

    _isLoading = false;
    notifyListeners();
  }
}
