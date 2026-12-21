/// Turns numbers and symbols into the text shown on screen.
library;

/// 65432.1 -> "65,432.10". Cheap coins get four decimals (0.5234).
String formatPrice(double price) {
  final text = price.toStringAsFixed(price >= 10 ? 2 : 4);
  final parts = text.split('.');
  // Put a comma before every group of three digits.
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  return '$whole.${parts[1]}';
}

/// 2.5 -> "+2.50%".
String formatPercent(double percent) {
  final sign = percent >= 0 ? '+' : '';
  return '$sign${percent.toStringAsFixed(2)}%';
}

/// "BTCUSDT" -> "BTC".
String coinName(String symbol) => symbol.replaceAll('USDT', '');
