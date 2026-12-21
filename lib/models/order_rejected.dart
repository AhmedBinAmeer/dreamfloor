/// Thrown when an order breaks a rule. The message is shown to the user.
class OrderRejected implements Exception {
  OrderRejected(this.message);

  final String message;

  @override
  String toString() => message;
}
