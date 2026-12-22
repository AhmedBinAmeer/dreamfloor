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
  final Map<String, List<double>> _sparklines = {}; // symbol -> closes
  bool _isDisposed = false;
  Set<String> _extra = {}; // favourites outside the default five

  List<Ticker> get tickers => _tickers;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<double> sparkline(String symbol) => _sparklines[symbol] ?? const [];

  /// Favourites are listed with the default coins.
  Future<void> setFavourites(Set<String> favourites) async {
    final extra = favourites.difference(MarketRepository.watchlist);
    if (setEquals(extra, _extra)) return;
    _extra = extra;
    // A coin that is no longer a favourite leaves at once.
    _tickers = [
      for (final t in _tickers)
        if (_symbols.contains(t.symbol)) t,
    ];
    await load();
  }

  Set<String> get _symbols => {...MarketRepository.watchlist, ..._extra};

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners(); // tells the screen to rebuild (show the spinner)

    try {
      // Offline-first: show the saved prices while the new ones load.
      if (_tickers.isEmpty) {
        _tickers = await _repository.cachedWatchlist(_extra);
        notifyListeners();
      }
      _tickers = await _repository.fetchWatchlist(_extra);
      onFetched?.call(_tickers);
    } catch (e) {
      _error = e.toString(); // any older prices stay on screen
    }

    _isLoading = false;
    notifyListeners();
    await _loadSparklines(); // after the prices, which matter more
  }

  /// Saved closes first, then fresh ones. A failure only leaves a card
  /// without its little chart, so it is not reported.
  Future<void> _loadSparklines() async {
    await Future.wait(
      _symbols.map((symbol) async {
        try {
          if (!_sparklines.containsKey(symbol)) {
            _sparklines[symbol] = await _repository.cachedSparkline(symbol);
          }
          _sparklines[symbol] = await _repository.fetchSparkline(symbol);
        } catch (_) {}
      }),
    );
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
