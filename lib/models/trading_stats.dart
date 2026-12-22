import 'order.dart';

/// Numbers for the Profile screen, worked out from the filled orders.
class TradingStats {
  const TradingStats({
    required this.trades,
    required this.buys,
    required this.volume,
    this.favouriteSymbol,
  });

  final int trades;
  final int buys;
  final double volume; // total USDT traded, before fees
  final String? favouriteSymbol; // the most traded coin

  int get sells => trades - buys;

  factory TradingStats.from(List<Order> history) {
    // Map of symbol -> how many times it was traded.
    final counts = <String, int>{};
    var buys = 0;
    var volume = 0.0;
    for (final order in history) {
      counts[order.symbol] = (counts[order.symbol] ?? 0) + 1;
      if (order.side == OrderSide.buy) buys++;
      volume += order.total;
    }
    String? favourite;
    for (final symbol in counts.keys) {
      if (favourite == null || counts[symbol]! > counts[favourite]!) {
        favourite = symbol;
      }
    }
    return TradingStats(
      trades: history.length,
      buys: buys,
      volume: volume,
      favouriteSymbol: favourite,
    );
  }
}
