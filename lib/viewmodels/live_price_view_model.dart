import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/ticker.dart';
import '../repositories/market_repository.dart';
import '../services/connectivity_service.dart';
import '../services/price_socket.dart';

/// The single place holding the latest price of every coin, whether it came
/// from the WebSocket or from a REST request.
class LivePriceViewModel extends ChangeNotifier {
  LivePriceViewModel(
    this._socket,
    this._repository,
    ConnectivityService connectivity, {
    this.onPrices,
  }) {
    _priceSubscription = _socket.prices.listen(_add);
    _statusSubscription = _socket.connectionChanges.listen(_onConnection);
    _networkSubscription = connectivity.onlineChanges.listen(_onNetwork);
    _socket.connect();
  }

  final PriceSocket _socket;
  final MarketRepository _repository;

  // Told about every new price, so pending limit orders can be filled.
  final void Function(Map<String, double> prices)? onPrices;

  late final StreamSubscription<Ticker> _priceSubscription;
  late final StreamSubscription<bool> _statusSubscription;
  late final StreamSubscription<bool> _networkSubscription;

  final Map<String, Ticker> _latest = {};
  // Symbols whose price is recent enough to trade on, each with a timer
  // that removes it if nothing newer arrives.
  final Map<String, Timer> _recent = {};
  final Map<String, DateTime> _savedAt = {};
  bool _isForeground = true;
  bool _isDisposed = false;
  bool _isSlow = false; // battery-aware mode
  Timer? _slowTimer; // the redraw that is waiting

  static const slowInterval = Duration(seconds: 5);

  // Coins streamed besides the five default ones.
  Set<String> _held = {}; // held, pending, favourite or with an alert
  String? _viewing; // the coin whose screen is open

  /// With a low battery the screens redraw less often. Prices still arrive,
  /// so orders and targets are still checked.
  set slowUpdates(bool slow) => _isSlow = slow;

  void _announcePrice() {
    if (!_isSlow) {
      notifyListeners();
      return;
    }
    // One redraw shows everything that arrived during the wait.
    if (_slowTimer?.isActive ?? false) return;
    _slowTimer = Timer(slowInterval, notifyListeners);
  }

  Ticker? latest(String symbol) => _latest[symbol];

  /// Called when the user's coins change, so their prices stream too.
  void track(Set<String> symbols) {
    _held = symbols;
    _watch();
    _loadSaved(symbols);
  }

  /// Offline, the last saved price is still better than none. It is not
  /// marked as recent, so nothing can be traded on it.
  Future<void> _loadSaved(Set<String> symbols) async {
    var added = false;
    for (final ticker in await _repository.cachedWatchlist(symbols)) {
      if (_latest.containsKey(ticker.symbol)) continue;
      _latest[ticker.symbol] = ticker;
      added = true;
    }
    if (added && !_isDisposed) notifyListeners();
  }

  /// The detail screen of [symbol] is open; null when it closes.
  void view(String? symbol) {
    _viewing = symbol;
    _watch();
  }

  void _watch() =>
      _socket.watch({...MarketRepository.watchlist, ..._held, ?_viewing});

  bool isRecent(String symbol) => _recent.containsKey(symbol);

  /// Prices fetched with REST arrive here.
  void addFetched(List<Ticker> tickers) => tickers.forEach(_add);

  void _add(Ticker ticker) {
    final symbol = ticker.symbol;
    _latest[symbol] = ticker;
    _recent[symbol]?.cancel();
    _recent[symbol] = Timer(const Duration(seconds: 20), () {
      _recent.remove(symbol);
      notifyListeners();
    });
    onPrices?.call({symbol: ticker.price});

    // Keep the offline cache fresh, but not on every message.
    final saved = _savedAt[symbol];
    final now = DateTime.now();
    if (saved == null || now.difference(saved).inSeconds >= 5) {
      _savedAt[symbol] = now;
      _repository.saveTicker(ticker);
    }
    _announcePrice(); // screens rebuild with the new price
  }

  void _onConnection(bool connected) {
    if (connected) return;
    _forgetRecent(); // without a connection no price can be trusted
    notifyListeners();
  }

  void _forgetRecent() {
    for (final timer in _recent.values) {
      timer.cancel();
    }
    _recent.clear();
  }

  void _onNetwork(bool online) {
    if (!_isForeground) return;
    // Start a new connection at once when the network returns, instead of
    // waiting for the next retry (also needed when Wi-Fi changes to data).
    _socket.disconnect();
    if (online) _socket.connect();
  }

  /// The app went to the background: stop using data and battery.
  void pause() {
    if (!_isForeground) return;
    _isForeground = false;
    _socket.disconnect();
    for (final ticker in _latest.values) {
      _repository.saveTicker(ticker);
    }
  }

  /// The app is visible again.
  void resume() {
    if (_isForeground) return;
    _isForeground = true;
    _socket.connect();
  }

  @override
  void dispose() {
    _isDisposed = true;
    // Stop listening first, so closing the socket notifies nobody.
    _priceSubscription.cancel();
    _statusSubscription.cancel();
    _networkSubscription.cancel();
    _socket.disconnect();
    _forgetRecent();
    _slowTimer?.cancel();
    super.dispose();
  }
}
