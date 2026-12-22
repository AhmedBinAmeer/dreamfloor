/// Understands spoken (or typed) orders such as "buy 500 USDT of bitcoin".
/// Pure Dart, so it is easy to unit test.
library;

import '../models/order.dart';

/// What was asked for. It only fills in the order form; it never trades.
class VoiceOrder {
  const VoiceOrder({
    required this.side,
    required this.symbol,
    required this.amount,
    required this.inUsdt,
  });

  final OrderSide side;
  final String symbol;
  final double amount;
  final bool inUsdt; // true: amount of money, false: number of coins
}

const _coins = {
  'bitcoin': 'BTCUSDT',
  'btc': 'BTCUSDT',
  'ethereum': 'ETHUSDT',
  'ether': 'ETHUSDT',
  'eth': 'ETHUSDT',
  'bnb': 'BNBUSDT',
  'binance': 'BNBUSDT',
  'solana': 'SOLUSDT',
  'sol': 'SOLUSDT',
  'ripple': 'XRPUSDT',
  'xrp': 'XRPUSDT',
};

const _money = {'usdt', 'usd', 'dollar', 'dollars', 'tether', 'worth', 'of'};

/// Null if the sentence is not clearly an order.
VoiceOrder? parseVoiceOrder(String text) {
  // "$1,500" becomes the two words "$" and "1500".
  final words = text
      .toLowerCase()
      .replaceAll(RegExp(r'(?<=\d),(?=\d{3})'), '')
      .replaceAll(r'$', r' $ ')
      // A full stop ends a sentence unless a digit follows it ("0.5").
      .replaceAll(RegExp(r'\.(?!\d)'), ' ')
      .split(RegExp(r'[^a-z0-9.$]+'))
      .where((w) => w.isNotEmpty)
      .toList();

  final buy = words.contains('buy');
  if (buy == words.contains('sell')) return null; // neither, or both

  final symbols = {
    for (final word in words)
      if (_coins[word] != null) _coins[word]!,
  };
  final numbers = [
    for (var i = 0; i < words.length; i++)
      if (double.tryParse(words[i]) != null) i,
  ];
  // Two coins or two numbers would be guesswork, so they are refused.
  if (symbols.length != 1 || numbers.length != 1) return null;

  final at = numbers.single;
  final amount = double.parse(words[at]);
  if (!amount.isFinite || amount <= 0) return null;
  // "500 usdt", "500 dollars", "500 of" and "$500" mean money.
  // "2 ethereum" means two coins.
  final next = at + 1 < words.length ? words[at + 1] : '';
  final previous = at > 0 ? words[at - 1] : '';

  return VoiceOrder(
    side: buy ? OrderSide.buy : OrderSide.sell,
    symbol: symbols.single,
    amount: amount,
    inUsdt: _money.contains(next) || previous == r'$',
  );
}
