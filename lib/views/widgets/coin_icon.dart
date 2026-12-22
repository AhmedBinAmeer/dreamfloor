import 'package:flutter/material.dart';

import 'formatters.dart';

/// The coin's logo, downloaded from the internet (a network image).
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, required this.symbol, this.size = 40});

  final String symbol;
  final double size;

  // A free (CC0) icon set: github.com/spothq/cryptocurrency-icons
  static const _icons =
      'https://cdn.jsdelivr.net/gh/spothq/cryptocurrency-icons@master/128/color';

  @override
  Widget build(BuildContext context) {
    final name = coinName(symbol);
    return Image.network(
      '$_icons/${name.toLowerCase()}.png',
      width: size,
      height: size,
      excludeFromSemantics: true, // the name is written next to it
      // Fallback when offline or missing: the first letter in a circle.
      errorBuilder: (context, error, stack) => ExcludeSemantics(
        child: CircleAvatar(radius: size / 2, child: Text(name[0])),
      ),
    );
  }
}
