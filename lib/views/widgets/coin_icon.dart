import 'package:flutter/material.dart';

import 'formatters.dart';

/// The coin's logo, downloaded from the internet (a network image).
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, required this.symbol});

  final String symbol;

  // A free (CC0) icon set: github.com/spothq/cryptocurrency-icons
  static const _icons =
      'https://cdn.jsdelivr.net/gh/spothq/cryptocurrency-icons@master/128/color';

  @override
  Widget build(BuildContext context) {
    final name = coinName(symbol);
    return Image.network(
      '$_icons/${name.toLowerCase()}.png',
      width: 40,
      height: 40,
      // Fallback when offline or missing: the first letter in a circle.
      errorBuilder: (context, error, stack) =>
          CircleAvatar(child: Text(name[0])),
    );
  }
}
