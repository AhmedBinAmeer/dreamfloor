import 'package:dreamfloor/models/portfolio_summary.dart';
import 'package:dreamfloor/models/position.dart';
import 'package:dreamfloor/models/ticker.dart';
import 'package:dreamfloor/models/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final btc = Position(symbol: 'BTCUSDT', quantity: 2, averagePrice: 100);

  test('adds cash and positions at the current price', () {
    final summary = PortfolioSummary(
      Wallet(balance: 99800),
      [btc],
      {'BTCUSDT': 150},
    );
    expect(summary.holdings, {'BTCUSDT': 300});
    expect(summary.total, 100100);
    expect(summary.profit, 100);
    expect(summary.profitPercent, closeTo(0.1, 1e-9));
  });

  test('a coin with no price is valued at its cost', () {
    final summary = PortfolioSummary(Wallet(balance: 99000), [btc], {});
    expect(summary.total, 99200);
    expect(summary.profit, -800);
  });

  test("today's change is what the coins held gained in 24 hours", () {
    Ticker ticker(String symbol, double price, double percent) => Ticker(
      symbol: symbol,
      price: price,
      changePercent: percent,
      high: price,
      low: price,
      volume: 0,
    );
    final eth = Position(symbol: 'ETHUSDT', quantity: 1, averagePrice: 50);
    final change = PortfolioSummary.dayChange(
      [btc, eth],
      {
        // 2 BTC now worth 220 after +10%: they were worth 200 yesterday.
        'BTCUSDT': ticker('BTCUSDT', 110, 10),
        // 1 ETH now worth 75 after -25%: it was worth 100.
        'ETHUSDT': ticker('ETHUSDT', 75, -25),
      },
    );
    expect(change, closeTo(20 - 25, 1e-9));
    // A coin with no ticker does not count.
    expect(PortfolioSummary.dayChange([btc], {}), 0);
  });
}
