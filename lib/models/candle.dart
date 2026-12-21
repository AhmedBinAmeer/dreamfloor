/// One bar of a price chart: what the price did during one time period.
class Candle {
  const Candle({
    required this.openTime,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  final DateTime openTime;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;

  /// Factory constructor: builds a Candle from our own map format.
  factory Candle.fromJson(Map<String, dynamic> json) {
    return Candle(
      openTime: DateTime.fromMillisecondsSinceEpoch(json['openTime'] as int),
      // "as num" accepts both 5 and 5.0 from the JSON.
      open: (json['open'] as num).toDouble(),
      high: (json['high'] as num).toDouble(),
      low: (json['low'] as num).toDouble(),
      close: (json['close'] as num).toDouble(),
      volume: (json['volume'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'openTime': openTime.millisecondsSinceEpoch,
    'open': open,
    'high': high,
    'low': low,
    'close': close,
    'volume': volume,
  };
}
