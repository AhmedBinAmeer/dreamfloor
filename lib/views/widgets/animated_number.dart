import 'package:flutter/material.dart';

import '../../l10n/translations.dart';

/// A number that counts up or down to its new value instead of jumping.
class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber({
    super.key,
    required this.value,
    required this.format,
    this.style,
  });

  final double value;
  final String Function(double value) format; // e.g. formatPrice
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    // The phone's "remove animations" setting switches the counting off.
    final still = MediaQuery.disableAnimationsOf(context);
    // TweenAnimationBuilder animates from the value it is showing to the new
    // `end`, rebuilding the Text on every frame. No controller is needed.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value),
      duration: still ? Duration.zero : const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      builder: (context, shown, _) => Text(
        context.ltr(format(shown)),
        // Screen readers get the real value, not an in-between one.
        semanticsLabel: format(value),
        style: style,
      ),
    );
  }
}
