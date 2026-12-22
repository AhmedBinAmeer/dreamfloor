import '../models/portfolio_summary.dart';
import '../repositories/home_widget_repository.dart';
import '../services/background_scheduler.dart';
import 'auth_view_model.dart';
import 'live_price_view_model.dart';
import 'trading_view_model.dart';

/// Keeps what is outside the app up to date: the home screen widget and the
/// background alert checks. It has no screen of its own.
class HomeWidgetViewModel {
  HomeWidgetViewModel(
    this._repository,
    this._scheduler,
    this._auth,
    this._trading,
    this._live, {
    required this.saveSignedIn,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _auth.addListener(_onAuth);
    _trading.addListener(_onTrade);
    _live.addListener(_onPrice);
    _onAuth();
  }

  // Prices change every second; the widget does not need that.
  static const _pause = Duration(seconds: 30);

  final HomeWidgetRepository _repository;
  final BackgroundScheduler? _scheduler; // null in tests
  final AuthViewModel _auth;
  final TradingViewModel _trading;
  final LivePriceViewModel _live;
  final Future<void> Function(bool signedIn) saveSignedIn;
  final DateTime Function() _clock;

  bool? _signedIn;
  DateTime? _updatedAt;

  void _onAuth() {
    final signedIn = _auth.isSignedIn;
    if (signedIn == _signedIn) return;
    // While a saved login is still being checked, change nothing.
    if (!signedIn && _auth.isBusy) return;
    _signedIn = signedIn;
    saveSignedIn(signedIn);
    if (signedIn) {
      _scheduler?.start();
      _update();
    } else {
      _scheduler?.stop();
      _repository.clear();
    }
  }

  void _onTrade() => _update(); // the holdings changed: at once

  void _onPrice() {
    final last = _updatedAt;
    if (last != null && _clock().difference(last) < _pause) return;
    _update();
  }

  void _update() {
    if (_signedIn != true || !_trading.isLoaded) return;
    final prices = <String, double>{};
    for (final position in _trading.positions) {
      final ticker = _live.latest(position.symbol);
      // Without every price the total would be wrong, so wait.
      if (ticker == null) return;
      prices[position.symbol] = ticker.price;
    }
    _updatedAt = _clock();
    _repository.save(
      PortfolioSummary(_trading.wallet, _trading.positions, prices),
      _clock(),
    );
  }

  void dispose() {
    _auth.removeListener(_onAuth);
    _trading.removeListener(_onTrade);
    _live.removeListener(_onPrice);
  }
}
