import 'dart:async';

import 'package:flutter/foundation.dart';

import '../engine/trading_engine.dart';
import '../models/candle.dart';
import '../models/order.dart';
import '../models/position.dart';
import '../models/wallet.dart';
import '../repositories/backtest_repository.dart';
import 'price_detail_view_model.dart';

/// Replays past candles one by one, with its own wallet. Nothing here touches
/// the real paper portfolio.
class ReplayViewModel extends ChangeNotifier {
  ReplayViewModel(this._repository);

  final BacktestRepository _repository;
  final _engine = TradingEngine();

  static const startBalance = 10000.0;
  static const context = 50; // candles already visible at the start
  static const length = 500; // most candles to replay
  static const speeds = [1, 2, 5]; // candles per second

  List<Candle> _candles = [];
  int _visible = 0; // how many candles have been revealed
  Wallet _wallet = Wallet(balance: startBalance);
  Position? _position;
  String _symbol = '';
  int _speed = 1;
  Timer? _timer;
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasStarted => _candles.isNotEmpty;
  bool get isPlaying => _timer != null;
  bool get isFinished => hasStarted && _visible >= _candles.length;
  int get speed => _speed;
  String get symbol => _symbol;
  List<Candle> get shown => _candles.sublist(0, _visible);
  int get remaining => _candles.length - _visible;
  double get price => _candles[_visible - 1].close;
  double get balance => _wallet.balance;
  double get holding => _position?.quantity ?? 0;
  double get value => balance + (hasStarted ? holding * price : 0);
  double get profit => value - startBalance;

  /// Downloads the candles around [date] and shows the ones before it.
  Future<void> start(String symbol, String interval, DateTime date) async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final step = PriceDetailViewModel.intervals[interval]!;
      var end = date.add(step * length);
      if (end.isAfter(DateTime.now())) end = DateTime.now();
      final candles = await _repository.history(
        symbol,
        interval,
        step,
        date.subtract(step * context),
        end,
      );
      final first = candles.indexWhere((c) => !c.openTime.isBefore(date));
      if (first < 0) {
        _error = 'There are no candles after this date. Pick an earlier one.';
      } else {
        _symbol = symbol;
        _candles = candles;
        _visible = first == 0 ? 1 : first;
        _wallet = Wallet(balance: startBalance);
        _position = null;
      }
    } catch (e) {
      _error = e.toString();
    }
    _isLoading = false;
    notifyListeners();
  }

  void play() {
    if (isFinished) return;
    _timer?.cancel();
    // Timer.periodic calls step() again and again until it is cancelled.
    _timer = Timer.periodic(
      Duration(milliseconds: 1000 ~/ _speed),
      (_) => step(),
    );
    notifyListeners();
  }

  void pause() {
    if (_timer == null) return;
    _timer!.cancel();
    _timer = null;
    notifyListeners();
  }

  /// Reveals the next candle.
  void step() {
    if (!hasStarted || isFinished) return;
    _visible++;
    if (isFinished) {
      _timer?.cancel();
      _timer = null;
    }
    notifyListeners();
  }

  void setSpeed(int speed) {
    _speed = speed;
    if (isPlaying) play(); // restart the timer at the new speed
    notifyListeners();
  }

  /// Spends [fraction] of the replay money at the newest candle's close.
  bool buy(double fraction) =>
      _trade(OrderSide.buy, _engine.buyQuantity(balance * fraction, price));

  /// Sells [fraction] of the coins held.
  bool sell(double fraction) => _trade(OrderSide.sell, holding * fraction);

  /// False if there was nothing to trade.
  bool _trade(OrderSide side, double quantity) {
    try {
      final trade = _engine.placeOrder(
        symbol: _symbol,
        side: side,
        type: OrderType.market,
        quantity: quantity,
        marketPrice: price,
        wallet: _wallet,
        position: _position,
        pending: const [],
        now: _candles[_visible - 1].openTime,
      );
      _wallet = trade.wallet!;
      _position = trade.position!.quantity == 0 ? null : trade.position;
      _error = null;
      notifyListeners();
      return true;
    } on OrderRejected catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
  }

  /// Back to the choice of coin and date.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _candles = [];
    _visible = 0;
    _wallet = Wallet(balance: startBalance);
    _position = null;
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
