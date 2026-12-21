/// A price alert: tell the user when a coin crosses a target price.
class Alert {
  const Alert({
    this.id,
    required this.symbol,
    required this.targetPrice,
    required this.isAbove,
    this.isActive = true,
    required this.createdAt,
  });

  final int? id; // null until the database has saved it
  final String symbol;
  final double targetPrice;
  final bool isAbove; // true: alert when the price rises above the target
  final bool isActive;
  final DateTime createdAt;

  /// True once [price] is on the far side of the target.
  bool isReachedBy(double price) =>
      isAbove ? price >= targetPrice : price <= targetPrice;

  Alert withId(int newId) => _copy(id: newId);

  /// The same alert after it has fired.
  Alert triggered() => _copy(isActive: false);

  Alert _copy({int? id, bool? isActive}) => Alert(
    id: id ?? this.id,
    symbol: symbol,
    targetPrice: targetPrice,
    isAbove: isAbove,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
  );

  // SQLite has no true/false type, so booleans are saved as 1 or 0.
  factory Alert.fromJson(Map<String, dynamic> json) {
    return Alert(
      id: json['id'] as int?,
      symbol: json['symbol'] as String,
      targetPrice: (json['targetPrice'] as num).toDouble(),
      isAbove: json['isAbove'] == 1,
      isActive: json['isActive'] == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'targetPrice': targetPrice,
    'isAbove': isAbove ? 1 : 0,
    'isActive': isActive ? 1 : 0,
    'createdAt': createdAt.millisecondsSinceEpoch,
  };
}
