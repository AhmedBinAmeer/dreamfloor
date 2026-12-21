import 'package:dreamfloor/models/portfolio_summary.dart';
import 'package:dreamfloor/models/position.dart';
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
}
