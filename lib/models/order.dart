enum OrderSide { buy, sell }

enum OrderType { market, limit }

enum OrderStatus { pending, filled, cancelled }

/// A request to buy or sell a coin.
/// The fields are private (encapsulation): other files can read them through
/// getters but cannot change them.
class Order {
  Order({
    required String symbol,
    required OrderSide side,
    required OrderType type,
    required double quantity,
    required double price,
    required DateTime createdAt,
    OrderStatus status = OrderStatus.pending,
  }) : _symbol = symbol,
       _side = side,
       _type = type,
       _quantity = quantity,
       _price = price,
       _createdAt = createdAt,
       _status = status {
    if (quantity <= 0 || price <= 0) {
      throw ArgumentError('Quantity and price must be more than zero.');
    }
  }

  final String _symbol;
  final OrderSide _side;
  final OrderType _type;
  final double _quantity;
  final double _price;
  final DateTime _createdAt;
  final OrderStatus _status;

  String get symbol => _symbol;
  OrderSide get side => _side;
  OrderType get type => _type;
  double get quantity => _quantity;
  double get price => _price;
  DateTime get createdAt => _createdAt;
  OrderStatus get status => _status;

  /// Value of the order before fees.
  double get total => _quantity * _price;

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      symbol: json['symbol'] as String,
      // byName turns the saved text "buy" back into OrderSide.buy.
      side: OrderSide.values.byName(json['side'] as String),
      type: OrderType.values.byName(json['type'] as String),
      quantity: (json['quantity'] as num).toDouble(),
      price: (json['price'] as num).toDouble(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      status: OrderStatus.values.byName(json['status'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'symbol': _symbol,
    'side': _side.name,
    'type': _type.name,
    'quantity': _quantity,
    'price': _price,
    'createdAt': _createdAt.millisecondsSinceEpoch,
    'status': _status.name,
  };
}
