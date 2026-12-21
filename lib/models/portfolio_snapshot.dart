import 'position.dart';
import 'wallet.dart';

/// The portfolio summary that is copied to Firestore.
class PortfolioSnapshot {
  const PortfolioSnapshot({required this.wallet, required this.positions});

  final Wallet wallet;
  final List<Position> positions;

  factory PortfolioSnapshot.fromJson(Map<String, dynamic> json) {
    return PortfolioSnapshot(
      wallet: Wallet.fromJson(json),
      positions: [
        for (final p in json['positions'] as List)
          Position.fromJson(Map<String, dynamic>.from(p as Map)),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    ...wallet.toJson(),
    'positions': [for (final p in positions) p.toJson()],
  };
}
