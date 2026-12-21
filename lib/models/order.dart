enum OrderSide { buy, sell }

enum OrderType { market, limit }

enum OrderStatus { pending, filled, cancelled }

/// A request to buy or sell a coin.
/// The fields are private (encapsulation): other files can read them through
/// getters but cannot change them.
class Order {
  Order({
    this._id,
    required this._symbol,
    required this._side,
    required this._type,
    required this._quantity,
    required this._price,
    required this._createdAt,
    this._status = OrderStatus.pending,
  }) {
    // "this._symbol" sets the private field; callers still write "symbol:".
    if (quantity <= 0 || price <= 0) {
      throw ArgumentError('Quantity and price must be more than zero.');
    }
  }

  final int? _id; // null until the database has saved it
  final String _symbol;
  final OrderSide _side;
  final OrderType _type;
  final double _quantity;
  final double _price;
  final DateTime _createdAt;
  final OrderStatus _status;

  int? get id => _id;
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
      id: json['id'] as int?,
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
    'id': _id,
    'symbol': _symbol,
    'side': _side.name,
    'type': _type.name,
    'quantity': _quantity,
    'price': _price,
    'createdAt': _createdAt.millisecondsSinceEpoch,
    'status': _status.name,
  };
}
