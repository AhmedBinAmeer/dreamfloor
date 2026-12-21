import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/ticker.dart';
import 'formatters.dart';
import 'price_flash.dart';

/// One coin in the watchlist: name, price and 24h change.
class CoinCard extends StatelessWidget {
  const CoinCard({super.key, required this.ticker, required this.onTap});

  final Ticker ticker;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final changeColor = ticker.isUp ? AppColors.neonTeal : AppColors.lossCoral;

    return Card(
      color: AppColors.navy,
      clipBehavior: Clip.antiAlias, // keeps the tap ripple inside the corners
      child: Center(
        child: ListTile(
          onTap: onTap,
          title: Text(
            coinName(ticker.symbol),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            'USDT',
            style: TextStyle(color: AppColors.mutedText),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              PriceFlash(
                price: ticker.price,
                child: Text(
                  formatPrice(ticker.price),
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.lightText,
                  ),
                ),
              ),
              Text(
                formatPercent(ticker.changePercent),
                style: TextStyle(color: changeColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
