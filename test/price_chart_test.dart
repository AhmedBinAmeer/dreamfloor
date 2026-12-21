import 'package:dreamfloor/models/candle.dart';
import 'package:dreamfloor/viewmodels/price_detail_view_model.dart';
import 'package:dreamfloor/views/widgets/price_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_market_repository.dart';

void main() {
  // 100 hourly candles whose closing price is their own number.
  final candles = [
    for (var i = 0; i < 100; i++)
      Candle(
        openTime: DateTime(2026, 1, 1).add(Duration(hours: i)),
        open: i + 1,
        high: i + 2,
        low: i + 0.5,
        close: i + 1,
        volume: 1,
      ),
  ];

  Future<void> showChart(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(height: 300, child: PriceChart(candles: candles)),
        ),
      ),
    );
  }

  int shown(WidgetTester tester) => tester
      .widget<CandlestickChart>(find.byType(CandlestickChart))
      .data
      .candlestickSpots
      .length;

  testWidgets('dragging shows the price under the finger', (tester) async {
    await showChart(tester);
    expect(find.textContaining('Price'), findsNothing);

    final box = tester.getRect(find.byType(PriceChart));
    final finger = await tester.startGesture(box.centerLeft + Offset(5, 0));
    await finger.moveBy(const Offset(40, 0));
    await finger.moveBy(const Offset(1000, 0)); // past the right edge
    await tester.pump();
    expect(find.textContaining('Price 100.00'), findsOneWidget);
    await finger.up();
  });

  testWidgets('pinching out shows fewer candles, pinching in more', (
    tester,
  ) async {
    await showChart(tester);
    expect(shown(tester), 40);
    final centre = tester.getCenter(find.byType(PriceChart));

    Future<void> pinch(double from, double to) async {
      final left = await tester.startGesture(centre - Offset(from, 0));
      final right = await tester.startGesture(centre + Offset(from, 0));
      for (var step = 1; step <= 10; step++) {
        final x = from + (to - from) * step / 10;
        await left.moveTo(centre - Offset(x, 0));
        await right.moveTo(centre + Offset(x, 0));
        await tester.pump();
      }
      await left.up();
      await right.up();
      await tester.pumpAndSettle();
    }

    await pinch(50, 200);
    final zoomedIn = shown(tester);
    expect(zoomedIn, lessThan(40));
    await pinch(200, 50);
    expect(shown(tester), greaterThan(zoomedIn));
  });

  test('a live price updates the last candle or starts the next', () async {
    final viewModel = PriceDetailViewModel(FakeMarketRepository(), 'BTCUSDT');
    await viewModel.load(); // one candle: 1 Jan, open 95, high 105, low 94
    final start = viewModel.candles.single.openTime;

    viewModel.addPrice(120, start.add(const Duration(minutes: 30)));
    expect(viewModel.candles.single.close, 120);
    expect(viewModel.candles.single.high, 120);
    expect(viewModel.candles.single.open, 95);

    viewModel.addPrice(80, start.add(const Duration(minutes: 90)));
    expect(viewModel.candles.length, 2);
    expect(
      viewModel.candles.last.openTime,
      start.add(const Duration(hours: 1)),
    );
    expect(viewModel.candles.last.open, 80);
  });
}
