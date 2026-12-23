import 'position.dart';
import 'ticker.dart';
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

  /// How much the coins held have gained or lost in value over the last
  /// 24 hours. A coin now worth `v` that is up `p`% was worth v / (1 + p/100)
  /// a day ago. Coins without a ticker count as unchanged.
  static double dayChange(
    List<Position> positions,
    Map<String, Ticker> tickers,
  ) {
    var change = 0.0;
    for (final position in positions) {
      final ticker = tickers[position.symbol];
      if (ticker == null) continue;
      final now = position.quantity * ticker.price;
      change += now - now / (1 + ticker.changePercent / 100);
    }
    return change;
  }

  /// The portfolio's value at each point of the coins' recent closes
  /// (oldest first), for a small chart. Coins without closes count at what
  /// was paid for them. Empty when no coin held has closes.
  static List<double> history(
    double cash,
    List<Position> positions,
    Map<String, List<double>> closes,
  ) {
    final series = [
      for (final p in positions)
        if ((closes[p.symbol] ?? const []).length >= 2) p.symbol,
    ];
    if (series.isEmpty) return const [];
    // The shortest series sets the length; all end at the same moment.
    final length = series
        .map((s) => closes[s]!.length)
        .reduce((a, b) => a < b ? a : b);
    return [
      for (var i = 0; i < length; i++)
        positions.fold(cash, (sum, p) {
          final c = closes[p.symbol];
          final price = c != null && c.length >= 2
              ? c[c.length - length + i]
              : p.averagePrice;
          return sum + p.quantity * price;
        }),
    ];
  }
}
