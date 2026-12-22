import 'package:dreamfloor/engine/trading_engine.dart';
import 'package:dreamfloor/models/order.dart';
import 'package:dreamfloor/models/position.dart';
import 'package:dreamfloor/models/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final engine = TradingEngine();

  TradeResult place(
    OrderSide side,
    double quantity, {
    OrderType type = OrderType.market,
    double price = 100,
    double? limit,
    Position? position,
    List<Order> pending = const [],
  }) {
    return engine.placeOrder(
      symbol: 'BTCUSDT',
      side: side,
      type: type,
      quantity: quantity,
      marketPrice: price,
      limitPrice: limit,
      wallet: Wallet(balance: 10000),
      position: position,
      pending: pending,
      now: DateTime(2026),
    );
  }

  Position holding(double quantity, [double average = 100]) =>
      Position(symbol: 'BTCUSDT', quantity: quantity, averagePrice: average);

  final rejected = throwsA(isA<OrderRejected>());

  test('a market buy takes the cost plus 0.1% fee', () {
    final result = place(OrderSide.buy, 10);
    expect(result.order.status, OrderStatus.filled);
    expect(result.wallet!.balance, closeTo(10000 - 1001, 1e-9));
    expect(result.position!.quantity, 10);
    expect(result.position!.averagePrice, 100);
  });

  test('a market sell pays out minus the fee and keeps the average', () {
    final result = place(OrderSide.sell, 4, price: 150, position: holding(10));
    expect(result.wallet!.balance, closeTo(10000 + 600 - 0.6, 1e-9));
    expect(result.position!.quantity, 6);
    expect(result.position!.averagePrice, 100);
  });

  test('selling everything leaves a quantity of zero', () {
    final result = place(OrderSide.sell, 10, position: holding(10));
    expect(result.position!.quantity, 0);
  });

  test('buying again gives the weighted average price', () {
    final result = place(OrderSide.buy, 30, price: 200, position: holding(10));
    expect(result.position!.quantity, 40);
    expect(result.position!.averagePrice, 175); // (10*100 + 30*200) / 40
  });

  test('the whole balance can be spent, fee included', () {
    final result = place(OrderSide.buy, engine.buyQuantity(10000, 100));
    expect(result.wallet!.balance, closeTo(0, 1e-6));
  });

  test('not enough balance is rejected, counting the fee', () {
    // 100 coins cost exactly 10,000, so the fee cannot be paid.
    expect(() => place(OrderSide.buy, 100), rejected);
  });

  test('selling more than owned is rejected', () {
    expect(() => place(OrderSide.sell, 1), rejected);
    expect(() => place(OrderSide.sell, 11, position: holding(10)), rejected);
  });

  test('bad amounts and a missing limit price are rejected', () {
    expect(() => place(OrderSide.buy, 0), rejected);
    expect(() => place(OrderSide.buy, double.nan), rejected);
    expect(() => place(OrderSide.buy, 1, type: OrderType.limit), rejected);
  });

  test('a limit order away from the price waits', () {
    final result = place(OrderSide.buy, 10, type: OrderType.limit, limit: 90);
    expect(result.order.status, OrderStatus.pending);
    expect(result.order.price, 90);
    expect(result.wallet, isNull);
    expect(result.position, isNull);
  });

  test('a limit order already reachable fills at the current price', () {
    final buy = place(OrderSide.buy, 1, type: OrderType.limit, limit: 120);
    expect(buy.order.status, OrderStatus.filled);
    expect(buy.order.price, 100);

    final sell = place(
      OrderSide.sell,
      1,
      type: OrderType.limit,
      limit: 80,
      position: holding(1),
    );
    expect(sell.order.price, 100);
  });

  test('a pending order fills once the price reaches it', () {
    final waiting = place(OrderSide.buy, 10, type: OrderType.limit, limit: 90);
    expect(engine.isReachable(OrderSide.buy, 90, 95), isFalse);
    expect(engine.isReachable(OrderSide.buy, 90, 89), isTrue);

    final result = engine.fill(
      waiting.order,
      wallet: Wallet(balance: 10000),
      position: null,
    );
    expect(result.order.status, OrderStatus.filled);
    expect(result.wallet!.balance, closeTo(10000 - 900.9, 1e-9));
  });

  test('pending orders hold back money and coins', () {
    final buy = place(
      OrderSide.buy,
      50,
      type: OrderType.limit,
      limit: 90,
    ).order;
    final wallet = Wallet(balance: 10000);
    expect(engine.availableBalance(wallet, [buy]), closeTo(5495.5, 1e-9));
    expect(() => place(OrderSide.buy, 60, pending: [buy]), rejected);

    final sell = place(
      OrderSide.sell,
      8,
      type: OrderType.limit,
      limit: 150,
      position: holding(10),
    ).order;
    expect(engine.availableQuantity('BTCUSDT', holding(10), [sell]), 2);
    expect(
      () => place(OrderSide.sell, 3, position: holding(10), pending: [sell]),
      rejected,
    );
  });

  test('unrealised profit and loss', () {
    expect(engine.unrealisedPnl(holding(2), 130), 60);
    expect(engine.unrealisedPnl(holding(2), 70), -60);
  });

  group('stop-loss and take-profit', () {
    final held = Position(
      symbol: 'BTCUSDT',
      quantity: 2,
      averagePrice: 100,
      stopLoss: 90,
      takeProfit: 120,
    );

    test('a target is hit at or beyond its price', () {
      expect(engine.targetHit(held, 100), isNull);
      expect(engine.targetHit(held, 90), TargetKind.stopLoss);
      expect(engine.targetHit(held, 80), TargetKind.stopLoss);
      expect(engine.targetHit(held, 120), TargetKind.takeProfit);
    });

    test('closing sells everything and charges the fee', () {
      final result = engine.closePosition(
        held,
        wallet: Wallet(balance: 0),
        marketPrice: 90,
        now: DateTime(2026),
      );
      expect(result.order.side, OrderSide.sell);
      expect(result.position!.quantity, 0);
      expect(result.wallet!.balance, closeTo(179.82, 0.000001));
    });

    test('targets on the wrong side of the price are refused', () {
      for (final (stop, take) in [
        (100.0, null),
        (null, 100.0),
        (-1.0, null),
        (double.nan, null),
      ]) {
        expect(
          () => engine.checkTargets(
            stopLoss: stop,
            takeProfit: take,
            marketPrice: 100,
          ),
          throwsA(isA<OrderRejected>()),
        );
      }
      engine.checkTargets(stopLoss: 90, takeProfit: 110, marketPrice: 100);
    });

    test('buying more keeps the targets', () {
      final result = engine.placeOrder(
        symbol: 'BTCUSDT',
        side: OrderSide.buy,
        type: OrderType.market,
        quantity: 1,
        marketPrice: 100,
        wallet: Wallet(),
        position: held,
        pending: const [],
        now: DateTime(2026),
      );
      expect(result.position!.stopLoss, 90);
      expect(result.position!.takeProfit, 120);
    });
  });
}
