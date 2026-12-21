/// How much of one coin the user owns and what they paid on average.
class Position {
  Position({
    required String symbol,
    required double quantity,
    required double averagePrice,
  }) : _symbol = symbol,
       _quantity = quantity,
       _averagePrice = averagePrice {
    if (quantity < 0 || averagePrice < 0) {
      throw ArgumentError('A position cannot be negative.');
    }
  }

  final String _symbol;
  final double _quantity;
  final double _averagePrice;

  String get symbol => _symbol;
  double get quantity => _quantity;
  double get averagePrice => _averagePrice;

  /// What the coins cost when they were bought.
  double get cost => _quantity * _averagePrice;

  factory Position.fromJson(Map<String, dynamic> json) {
    return Position(
      symbol: json['symbol'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      averagePrice: (json['averagePrice'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'symbol': _symbol,
    'quantity': _quantity,
    'averagePrice': _averagePrice,
  };
}
