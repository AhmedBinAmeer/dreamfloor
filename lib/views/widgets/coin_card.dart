import 'package:flutter/material.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/ticker.dart';
import 'animated_number.dart';
import 'coin_icon.dart';
import 'formatters.dart';
import 'price_flash.dart';
import 'sparkline.dart';
import 'motion.dart';

/// One coin in the watchlist: name, price and 24h change.
class CoinCard extends StatelessWidget {
  const CoinCard({
    super.key,
    required this.ticker,
    required this.onTap,
    required this.onLongPress,
    required this.isFavourite,
    this.closes = const [],
  });

  final Ticker ticker;
  final VoidCallback onTap;
  final VoidCallback onLongPress; // adds or removes a favourite
  final bool isFavourite;
  final List<double> closes; // hourly prices for the sparkline

  @override
  Widget build(BuildContext context) {
    final changeColor = ticker.isUp
        ? context.colors.primary
        : context.colors.error;

    // PressScale: the card dips slightly under the finger.
    return PressScale(
      child: Card(
        clipBehavior: Clip.antiAlias, // keeps the tap ripple inside the corners
        child: Center(
          child: ListTile(
            onTap: onTap,
            onLongPress: onLongPress,
            // Hero: the icon with the same tag on the next screen "flies" there.
            leading: Hero(
              tag: 'coin-${ticker.symbol}',
              child: CoinIcon(symbol: ticker.symbol),
            ),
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
                    padding: EdgeInsetsDirectional.only(start: 6),
                    child: Icon(
                      Icons.star,
                      size: 18,
                      color: context.colors.secondary,
                      semanticLabel: context.tr('Favourite'),
                    ),
                  ),
              ],
            ),
            // At very large text there is no room left for the sparkline.
            subtitle: MediaQuery.textScalerOf(context).scale(10) > 16
                ? Text(
                    'USDT',
                    style: TextStyle(color: context.colors.onSurfaceVariant),
                  )
                : Row(
                    children: [
                      Text(
                        'USDT',
                        style: TextStyle(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Sparkline(
                          // The last point follows the live price.
                          values: closes.isEmpty
                              ? closes
                              : [
                                  ...closes.take(closes.length - 1),
                                  ticker.price,
                                ],
                        ),
                      ),
                    ],
                  ),
            // scaleDown shrinks the price a little instead of overflowing when
            // the phone uses a large font size.
            trailing: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  PriceFlash(
                    price: ticker.price,
                    child: AnimatedNumber(
                      value: ticker.price,
                      format: formatPrice,
                      style: TextStyle(
                        fontSize: 16,
                        color: context.colors.onSurface,
                      ),
                    ),
                  ),
                  Text(
                    context.ltr(formatPercent(ticker.changePercent)),
                    style: TextStyle(color: changeColor),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
