import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../models/ticker.dart';
import 'coin_icon.dart';
import 'formatters.dart';
import 'price_flash.dart';

/// One coin in the watchlist: name, price and 24h change.
class CoinCard extends StatelessWidget {
  const CoinCard({
    super.key,
    required this.ticker,
    required this.onTap,
    required this.onLongPress,
    required this.isFavourite,
  });

  final Ticker ticker;
  final VoidCallback onTap;
  final VoidCallback onLongPress; // adds or removes a favourite
  final bool isFavourite;

  @override
  Widget build(BuildContext context) {
    final changeColor = ticker.isUp
        ? context.colors.primary
        : context.colors.error;

    return Card(
      color: context.colors.surfaceContainer,
      clipBehavior: Clip.antiAlias, // keeps the tap ripple inside the corners
      child: Center(
        child: ListTile(
          onTap: onTap,
          onLongPress: onLongPress,
          leading: CoinIcon(symbol: ticker.symbol),
          title: Row(
            children: [
              // Flexible lets a long name shrink instead of overflowing.
              Flexible(
                child: Text(
                  coinName(ticker.symbol),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (isFavourite)
                Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(
                    Icons.star,
                    size: 18,
                    color: context.colors.secondary,
                    semanticLabel: 'Favourite',
                  ),
                ),
            ],
          ),
          subtitle: Text(
            'USDT',
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
          // scaleDown shrinks the price a little instead of overflowing when
          // the phone uses a large font size.
          trailing: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                PriceFlash(
                  price: ticker.price,
                  child: Text(
                    formatPrice(ticker.price),
                    style: TextStyle(
                      fontSize: 16,
                      color: context.colors.onSurface,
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
      ),
    );
  }
}
