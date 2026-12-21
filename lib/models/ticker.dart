/// The latest price of one coin and how it moved in the last 24 hours.
class Ticker {
  const Ticker({
    required this.symbol,
    required this.price,
    required this.changePercent,
    required this.high,
    required this.low,
    required this.volume,
  });

  final String symbol; // e.g. BTCUSDT
  final double price;
  final double changePercent;
  final double high;
  final double low;
  final double volume;

  bool get isUp => changePercent >= 0;

  /// Reads Binance's 24hr ticker object. Binance sends numbers as strings,
  /// so each one is parsed.
  factory Ticker.fromJson(Map<String, dynamic> json) {
    return Ticker(
      symbol: json['symbol'] as String,
      price: double.parse(json['lastPrice'] as String),
      changePercent: double.parse(json['priceChangePercent'] as String),
      high: double.parse(json['highPrice'] as String),
      low: double.parse(json['lowPrice'] as String),
      volume: double.parse(json['volume'] as String),
    );
  }
}
