import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// The two-colour "Dreamfloor" name. Only used on dark backgrounds.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.fontSize = 24, this.letterSpacing = 0});

  final double fontSize;
  final double letterSpacing; // animated by the splash

  @override
  Widget build(BuildContext context) {
    // scaleDown shrinks the name instead of overflowing when the phone uses
    // a large font size.
    return FittedBox(
      fit: BoxFit.scaleDown,
      // Text.rich lets one line of text use more than one colour.
      child: Text.rich(
        const TextSpan(
          text: 'Dream',
          style: TextStyle(color: AppColors.lightText),
          children: [
            TextSpan(
              text: 'floor',
              style: TextStyle(color: AppColors.neonTeal),
            ),
          ],
        ),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          letterSpacing: letterSpacing,
        ),
      ),
    );
  }
}
