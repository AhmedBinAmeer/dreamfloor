/// The rules of paper trading. Pure Dart: no Flutter, database or internet,
/// which makes it easy to unit test.
library;

import '../models/order.dart';
import '../models/order_rejected.dart';
import '../models/position.dart';
import '../models/wallet.dart';

export '../models/order_rejected.dart';

/// What placing or filling an order leads to.
class TradeResult {
  const TradeResult({required this.order, this.wallet, this.position});

  final Order order;

  // Both are null for a pending limit order, because nothing has moved yet.
  final Wallet? wallet;
  final Position? position; // quantity 0 means everything was sold
}

enum TargetKind { stopLoss, takeProfit }

class TradingEngine {
  static const feeRate = 0.001; // 0.1% of the order value

  // Decimal numbers are not exact, so tiny differences are ignored.
  static const _moneyTolerance = 0.000001; // USDT
  static const _coinTolerance = 0.0000001; // coins

  double fee(double quantity, double price) => quantity * price * feeRate;

  /// Money that leaves the wallet for a buy.
  double buyCost(double quantity, double price) =>
      quantity * price + fee(quantity, price);

  /// Money that enters the wallet for a sell.
  double sellProceeds(double quantity, double price) =>
      quantity * price - fee(quantity, price);

  /// How many coins [usdt] buys once the fee is paid out of it too.
  double buyQuantity(double usdt, double price) =>
      usdt / (price * (1 + feeRate));

  /// A limit buy waits for the price to fall to the limit,
  /// a limit sell waits for it to rise to the limit.
  bool isReachable(OrderSide side, double limitPrice, double marketPrice) {
    return side == OrderSide.buy
        ? marketPrice <= limitPrice
        : marketPrice >= limitPrice;
  }

  /// The price an order would use if placed now.
  double orderPrice({
    required OrderSide side,
    required OrderType type,
    required double marketPrice,
    double? limitPrice,
  }) {
    if (type == OrderType.market || limitPrice == null) return marketPrice;
    return isReachable(side, limitPrice, marketPrice)
        ? marketPrice // already good enough, so it fills now
        : limitPrice;
  }

  /// Balance minus the money held back for pending buy orders.
  double availableBalance(Wallet wallet, List<Order> pending) {
    var held = 0.0;
    for (final order in pending) {
      if (order.side == OrderSide.buy) {
        held += buyCost(order.quantity, order.price);
      }
    }
    final free = wallet.balance - held;
    return free > 0 ? free : 0;
  }

  /// Coins owned minus those promised to pending sell orders.
  double availableQuantity(
    String symbol,
    Position? position,
    List<Order> pending,
  ) {
    var free = position?.quantity ?? 0;
    for (final order in pending) {
      if (order.side == OrderSide.sell && order.symbol == symbol) {
        free -= order.quantity;
      }
    }
    return free > _coinTolerance ? free : 0;
  }

  /// Checks a new order, then fills it or leaves it pending.
  /// [position] is what the user holds of this coin (null if none).
  TradeResult placeOrder({
    required String symbol,
    required OrderSide side,
    required OrderType type,
    required double quantity,
    required double marketPrice,
    double? limitPrice,
    required Wallet wallet,
    required Position? position,
    required List<Order> pending,
    required DateTime now,
  }) {
    if (!quantity.isFinite || quantity <= 0) {
      throw OrderRejected('Enter an amount above zero.');
    }
    if (type == OrderType.limit &&
        (limitPrice == null || !limitPrice.isFinite || limitPrice <= 0)) {
      throw OrderRejected('Enter a limit price above zero.');
    }
    final price = orderPrice(
      side: side,
      type: type,
      marketPrice: marketPrice,
      limitPrice: limitPrice,
    );

    if (side == OrderSide.buy) {
      final available = availableBalance(wallet, pending);
      if (buyCost(quantity, price) > available + _moneyTolerance) {
        throw OrderRejected('Not enough balance for this order.');
      }
    } else {
      final available = availableQuantity(symbol, position, pending);
      if (quantity > available + _coinTolerance) {
        throw OrderRejected('You do not have that many coins to sell.');
      }
    }

    final order = Order(
      symbol: symbol,
      side: side,
      type: type,
      quantity: quantity,
      price: price,
      createdAt: now,
    );
    final waits =
        type == OrderType.limit && !isReachable(side, limitPrice!, marketPrice);
    if (waits) return TradeResult(order: order);

    return fill(order, wallet: wallet, position: position);
  }

  /// Carries out an order at its price: moves the money and the coins.
  TradeResult fill(
    Order order, {
    required Wallet wallet,
    required Position? position,
  }) {
    final held = position?.quantity ?? 0;
    final average = position?.averagePrice ?? 0;
    double balance;
    double quantity;
    var newAverage = average;

    if (order.side == OrderSide.buy) {
      balance = wallet.balance - buyCost(order.quantity, order.price);
      quantity = held + order.quantity;
      // Weighted average: total paid for all coins / number of coins.
      newAverage = (held * average + order.quantity * order.price) / quantity;
    } else {
      balance = wallet.balance + sellProceeds(order.quantity, order.price);
      quantity = held - order.quantity; // selling keeps the average
    }

    if (balance < -_moneyTolerance) {
      throw OrderRejected('Not enough balance for this order.');
    }
    if (quantity < -_coinTolerance) {
      throw OrderRejected('You do not have that many coins to sell.');
    }

    return TradeResult(
      order: Order(
        id: order.id,
        symbol: order.symbol,
        side: order.side,
        type: order.type,
        quantity: order.quantity,
        price: order.price,
        createdAt: order.createdAt,
        status: OrderStatus.filled,
      ),
      wallet: Wallet(balance: balance > 0 ? balance : 0),
      position: Position(
        symbol: order.symbol,
        quantity: quantity > _coinTolerance ? quantity : 0,
        averagePrice: newAverage,
        // Buying more or selling a part keeps the targets.
        stopLoss: position?.stopLoss,
        takeProfit: position?.takeProfit,
      ),
    );
  }

  // ---------- Stop-loss and take-profit ----------

  /// A stop-loss must be below today's price and a take-profit above it,
  /// otherwise it would sell the moment it was saved.
  void checkTargets({
    double? stopLoss,
    double? takeProfit,
    required double marketPrice,
  }) {
    bool isPrice(double p) => p.isFinite && p > 0;
    if (stopLoss != null && (!isPrice(stopLoss) || stopLoss >= marketPrice)) {
      throw OrderRejected('The stop-loss must be below the current price.');
    }
    if (takeProfit != null &&
        (!isPrice(takeProfit) || takeProfit <= marketPrice)) {
      throw OrderRejected('The take-profit must be above the current price.');
    }
  }

  /// Which target, if any, [marketPrice] has reached.
  TargetKind? targetHit(Position position, double marketPrice) {
    final stop = position.stopLoss;
    final take = position.takeProfit;
    if (stop != null && marketPrice <= stop) return TargetKind.stopLoss;
    if (take != null && marketPrice >= take) return TargetKind.takeProfit;
    return null;
  }

  /// Sells the whole position at the current price.
  TradeResult closePosition(
    Position position, {
    required Wallet wallet,
    required double marketPrice,
    required DateTime now,
  }) {
    final order = Order(
      symbol: position.symbol,
      side: OrderSide.sell,
      type: OrderType.market,
      quantity: position.quantity,
      price: marketPrice,
      createdAt: now,
    );
    return fill(order, wallet: wallet, position: position);
  }

  /// Profit or loss if the coins were valued at [marketPrice] now.
  double unrealisedPnl(Position position, double marketPrice) =>
      (marketPrice - position.averagePrice) * position.quantity;
}
