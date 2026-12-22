import 'package:dreamfloor/models/candle.dart';
import 'package:dreamfloor/models/order.dart';
import 'package:dreamfloor/models/position.dart';
import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/models/wallet.dart';
import 'package:dreamfloor/views/widgets/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Candle survives toJson then fromJson', () {
    final candle = Candle.fromJson({
      'openTime': 1700000000000,
      'open': 1,
      'high': 2,
      'low': 0.5,
      'close': 1.5,
      'volume': 10,
    });
    expect(Candle.fromJson(candle.toJson()).toJson(), candle.toJson());
  });

  test('Ticker parses the strings Binance sends', () {
    final ticker = Ticker.fromJson({
      'symbol': 'BTCUSDT',
      'lastPrice': '65000.10',
      'priceChangePercent': '-2.5',
      'highPrice': '67000',
      'lowPrice': '64000',
      'volume': '1200.5',
    });
    expect(ticker.price, 65000.10);
    expect(ticker.isUp, isFalse);
  });

  test('Order reads back what it saved and works out its total', () {
    final order = Order(
      symbol: 'BTCUSDT',
      side: OrderSide.buy,
      type: OrderType.limit,
      quantity: 2,
      price: 50,
      createdAt: DateTime(2026, 1, 1),
    );
    final copy = Order.fromJson(order.toJson());
    expect(copy.side, OrderSide.buy);
    expect(copy.type, OrderType.limit);
    expect(copy.status, OrderStatus.pending);
    expect(copy.total, 100);
  });

  test('Order rejects a zero quantity', () {
    expect(
      () => Order(
        symbol: 'BTCUSDT',
        side: OrderSide.buy,
        type: OrderType.market,
        quantity: 0,
        price: 50,
        createdAt: DateTime(2026),
      ),
      throwsArgumentError,
    );
  });

  test('Position works out its cost and rejects negatives', () {
    final position = Position.fromJson({
      'symbol': 'ETHUSDT',
      'quantity': 3,
      'averagePrice': 10,
    });
    expect(position.cost, 30);
    expect(
      () => Position(symbol: 'ETHUSDT', quantity: -1, averagePrice: 10),
      throwsArgumentError,
    );
  });

  test('a new Wallet starts with 100,000 and cannot be negative', () {
    expect(Wallet().balance, 100000);
    expect(Wallet.fromJson({'balance': 25}).balance, 25);
    expect(() => Wallet(balance: -1), throwsArgumentError);
  });

  test('prices and percentages are formatted for the screen', () {
    expect(formatPrice(65432.1), '65,432.10');
    expect(formatPrice(1234567), '1,234,567.00');
    expect(formatPrice(0.5234), '0.5234');
    expect(formatPrice(0.00001234), '0.00001234'); // not 0.0000
    expect(formatPercent(2.5), '+2.50%');
    expect(formatPercent(-2.5), '-2.50%');
    expect(coinName('BTCUSDT'), 'BTC');
  });
}
