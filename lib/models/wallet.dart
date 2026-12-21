/// The virtual USDT the user can spend. No real money is involved.
class Wallet {
  Wallet({double balance = startingBalance}) : _balance = balance {
    if (balance < 0) {
      throw ArgumentError('A wallet balance cannot be negative.');
    }
  }

  static const double startingBalance = 100000;

  // Private and final: the trading engine returns a new Wallet after a trade.
  final double _balance;

  double get balance => _balance;

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(balance: (json['balance'] as num).toDouble());
  }

  Map<String, dynamic> toJson() => {'balance': _balance};
}
