import '../models/candle.dart';

/// Adapter pattern: Binance sends each candle as a plain array, for example
/// [openTime, "open", "high", "low", "close", "volume", closeTime, ...].
/// This class converts that shape into the app's Candle model, so the rest of
/// the app never depends on Binance's format.
class BinanceCandleAdapter {
  Candle adapt(List<dynamic> row) {
    return Candle(
      openTime: DateTime.fromMillisecondsSinceEpoch(row[0] as int),
      open: double.parse(row[1] as String),
      high: double.parse(row[2] as String),
      low: double.parse(row[3] as String),
      close: double.parse(row[4] as String),
      volume: double.parse(row[5] as String),
    );
  }

  /// Converts the whole response, which is a list of those arrays.
  List<Candle> adaptAll(List<dynamic> rows) {
    return rows.map((row) => adapt(row as List<dynamic>)).toList();
  }
}
