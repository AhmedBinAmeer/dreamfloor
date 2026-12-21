import 'position.dart';
import 'wallet.dart';

/// What the portfolio is worth at the current prices.
class PortfolioSummary {
  PortfolioSummary(
    Wallet wallet,
    List<Position> positions,
    Map<String, double> prices,
  ) : cash = wallet.balance,
      holdings = {
        // Without a price, a coin is valued at what was paid for it.
        for (final p in positions)
          p.symbol: p.quantity * (prices[p.symbol] ?? p.averagePrice),
      };

  final double cash;
  final Map<String, double> holdings; // symbol -> value in USDT

  double get total => holdings.values.fold(cash, (sum, value) => sum + value);

  /// Profit or loss since the start, fees included.
  double get profit => total - Wallet.startingBalance;

  double get profitPercent => profit / Wallet.startingBalance * 100;
}
