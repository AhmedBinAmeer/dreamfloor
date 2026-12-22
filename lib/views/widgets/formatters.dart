/// Turns numbers and symbols into the text shown on screen.
library;

/// Cheaper coins need more decimals: 0.00001234 would show as 0.0000.
int priceDecimals(double price) => price >= 10
    ? 2
    : price >= 0.01
    ? 4
    : 8;

/// 65432.1 -> "65,432.10". Cheap coins get four decimals (0.5234).
String formatPrice(double price) {
  final text = price.toStringAsFixed(priceDecimals(price));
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

/// Money always has two decimals: 100000 -> "100,000.00".
String formatMoney(double amount) {
  final parts = amount.toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  return '$whole.${parts[1]}';
}

/// Coins with up to eight decimals and no trailing zeros: 0.50000000 -> "0.5".
String formatQuantity(double quantity) {
  return quantity
      .toStringAsFixed(8)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

/// 5/3/2026 (day/month/year).
String formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
