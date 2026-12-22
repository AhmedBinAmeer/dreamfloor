/// How much of one coin the user owns and what they paid on average.
class Position {
  Position({
    required this._symbol,
    required this._quantity,
    required this._averagePrice,
    this._stopLoss,
    this._takeProfit,
  }) {
    // "this._symbol" sets the private field; callers still write "symbol:".
    if (quantity < 0 || averagePrice < 0) {
      throw ArgumentError('A position cannot be negative.');
    }
  }

  final String _symbol;
  final double _quantity;
  final double _averagePrice;
  final double? _stopLoss; // sell everything at or below this price
  final double? _takeProfit; // sell everything at or above this price

  String get symbol => _symbol;
  double get quantity => _quantity;
  double get averagePrice => _averagePrice;
  double? get stopLoss => _stopLoss;
  double? get takeProfit => _takeProfit;

  /// The same holding with new targets; null removes one.
  Position withTargets(double? stopLoss, double? takeProfit) => Position(
    symbol: _symbol,
    quantity: _quantity,
    averagePrice: _averagePrice,
    stopLoss: stopLoss,
    takeProfit: takeProfit,
  );

  /// What the coins cost when they were bought.
  double get cost => _quantity * _averagePrice;

  factory Position.fromJson(Map<String, dynamic> json) {
    return Position(
      symbol: json['symbol'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      averagePrice: (json['averagePrice'] as num).toDouble(),
      stopLoss: (json['stopLoss'] as num?)?.toDouble(),
      takeProfit: (json['takeProfit'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'symbol': _symbol,
    'quantity': _quantity,
    'averagePrice': _averagePrice,
    'stopLoss': _stopLoss,
    'takeProfit': _takeProfit,
  };
}
