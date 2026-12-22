import 'package:flutter/foundation.dart';

import '../engine/trading_engine.dart';
import '../models/order.dart';
import '../models/position.dart';
import '../models/wallet.dart';
import '../repositories/trading_repository.dart';

/// What an order would look like if placed now, for the live preview.
class OrderPreview {
  const OrderPreview({
    required this.price,
    required this.quantity,
    required this.fee,
    required this.total,
    required this.fillsNow,
  });

  final double price; // the price the order would use
  final double quantity; // coins
  final double fee; // USDT
  final double total; // USDT paid (buy) or received (sell)
  final bool fillsNow; // false means it would wait as a limit order
}

/// The user's portfolio, shared by The Dream tab and the order sheet.
class TradingViewModel extends ChangeNotifier {
  TradingViewModel(this._repository);

  final TradingRepository _repository;
  final _engine = TradingEngine();

  Wallet _wallet = Wallet();
  Map<String, Position> _positions = {};
  List<Order> _pending = [];
  List<Order> _history = [];
  bool _isLoaded = false;

  Wallet get wallet => _wallet;
  List<Position> get positions => _positions.values.toList();
  List<Order> get pendingOrders => _pending;
  List<Order> get history => _history; // filled orders, newest first
  bool get isLoaded => _isLoaded;

  double get availableBalance => _engine.availableBalance(_wallet, _pending);

  double availableQuantity(String symbol) =>
      _engine.availableQuantity(symbol, _positions[symbol], _pending);

  double unrealisedPnl(Position position, double marketPrice) =>
      _engine.unrealisedPnl(position, marketPrice);

  /// [amount] is USDT for a buy and coins for a sell.
  OrderPreview preview({
    required OrderSide side,
    required OrderType type,
    required double amount,
    required double marketPrice,
    double? limitPrice,
  }) {
    final limit = limitPrice != null && limitPrice > 0 ? limitPrice : null;
    final price = _engine.orderPrice(
      side: side,
      type: type,
      marketPrice: marketPrice,
      limitPrice: limit,
    );
    final isBuy = side == OrderSide.buy;
    var quantity = 0.0;
    if (amount.isFinite && amount > 0) {
      quantity = isBuy ? _engine.buyQuantity(amount, price) : amount;
    }
    return OrderPreview(
      price: price,
      quantity: quantity,
      fee: _engine.fee(quantity, price),
      total: isBuy
          ? _engine.buyCost(quantity, price)
          : _engine.sellProceeds(quantity, price),
      fillsNow:
          type == OrderType.market ||
          limit == null ||
          _engine.isReachable(side, limit, marketPrice),
    );
  }

  // Changes run one after another, so two of them can never spend the same
  // money or fill the same order twice. _queue is the last task started;
  // each new task is chained onto it with then(), so it waits its turn.
  Future<void> _queue = Future.value();

  Future<T> _oneAtATime<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> load() => _oneAtATime(_reload);

  /// Lets the login swap the stored portfolio while no trade can run.
  Future<void> replaceData(Future<void> Function() change) {
    return _oneAtATime(() async {
      await change();
      await _reload();
    });
  }

  Future<void> _reload() async {
    _wallet = await _repository.loadWallet();
    _positions = await _repository.loadPositions();
    _pending = await _repository.loadPendingOrders();
    _history = await _repository.loadHistory();
    _isLoaded = true;
    notifyListeners();
  }

  /// Returns the order as saved: filled or pending.
  /// Throws [OrderRejected] if it breaks a rule.
  Future<Order> placeOrder({
    required String symbol,
    required OrderSide side,
    required OrderType type,
    required double quantity,
    required double marketPrice,
    double? limitPrice,
  }) {
    return _oneAtATime(() async {
      final trade = _engine.placeOrder(
        symbol: symbol,
        side: side,
        type: type,
        quantity: quantity,
        marketPrice: marketPrice,
        limitPrice: limitPrice,
        wallet: _wallet,
        position: _positions[symbol],
        pending: _pending,
        now: DateTime.now(),
      );
      await _repository.saveTrade(trade);
      await _reload();
      return trade.order;
    });
  }

  /// Back to the starting balance with nothing owned.
  Future<void> resetWallet() {
    return _oneAtATime(() async {
      await _repository.reset();
      await _reload();
    });
  }

  /// Fills any pending limit order whose price has now been reached.
  /// Called with fresh prices only, never cached ones.
  /// Returns the orders that were filled, so the user can be told.
  Future<List<Order>> checkPendingOrders(Map<String, double> prices) {
    return _oneAtATime(() async {
      final filled = <Order>[];
      for (final order in List.of(_pending)) {
        final price = prices[order.symbol];
        if (price == null ||
            !_engine.isReachable(order.side, order.price, price)) {
          continue;
        }
        final trade = _engine.fill(
          order,
          wallet: _wallet,
          position: _positions[order.symbol],
        );
        await _repository.saveTrade(trade);
        await _reload();
        filled.add(trade.order);
      }
      return filled;
    });
  }

  /// Sets or removes (null) the targets of one coin.
  /// Throws [OrderRejected] if a target is on the wrong side of the price.
  Future<void> setTargets(
    String symbol, {
    double? stopLoss,
    double? takeProfit,
    required double marketPrice,
  }) {
    return _oneAtATime(() async {
      final position = _positions[symbol];
      if (position == null) {
        throw OrderRejected('You no longer hold this coin.');
      }
      _engine.checkTargets(
        stopLoss: stopLoss,
        takeProfit: takeProfit,
        marketPrice: marketPrice,
      );
      await _repository.saveTargets(position.withTargets(stopLoss, takeProfit));
      await _reload();
    });
  }

  /// Sells every position whose stop-loss or take-profit has been reached.
  /// Called with fresh prices only, never cached ones.
  Future<List<({Order order, TargetKind kind})>> checkTargets(
    Map<String, double> prices,
  ) {
    return _oneAtATime(() async {
      final sold = <({Order order, TargetKind kind})>[];
      for (final position in _positions.values.toList()) {
        final price = prices[position.symbol];
        if (price == null) continue;
        final kind = _engine.targetHit(position, price);
        if (kind == null) continue;
        // Coins promised to waiting sell orders are being sold now.
        for (final order in List.of(_pending)) {
          if (order.symbol == position.symbol && order.side == OrderSide.sell) {
            await _repository.cancelOrder(order);
          }
        }
        final trade = _engine.closePosition(
          position,
          wallet: _wallet,
          marketPrice: price,
          now: DateTime.now(),
        );
        await _repository.saveTrade(trade);
        await _reload();
        sold.add((order: trade.order, kind: kind));
      }
      return sold;
    });
  }

  Future<void> cancelOrder(Order order) {
    return _oneAtATime(() async {
      await _repository.cancelOrder(order);
      await _reload();
    });
  }
}
