import 'package:dreamfloor/adapters/binance_candle_adapter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final adapter = BinanceCandleAdapter();

  // The same shape Binance sends: numbers for times, strings for prices.
  final row = <dynamic>[
    1700000000000,
    '100.5',
    '110.0',
    '99.0',
    '105.25',
    '1234.5',
    1700003599999,
  ];

  test('converts one Binance array into a Candle', () {
    final candle = adapter.adapt(row);
    expect(candle.openTime.millisecondsSinceEpoch, 1700000000000);
    expect(candle.open, 100.5);
    expect(candle.high, 110);
    expect(candle.low, 99);
    expect(candle.close, 105.25);
    expect(candle.volume, 1234.5);
  });

  test('converts a list and keeps the order', () {
    final candles = adapter.adaptAll([
      row,
      [1700003600000, '1', '2', '0.5', '1.5', '3'],
    ]);
    expect(candles.length, 2);
    expect(candles.last.close, 1.5);
  });

  test('an empty response gives an empty list', () {
    expect(adapter.adaptAll([]), isEmpty);
  });
}
