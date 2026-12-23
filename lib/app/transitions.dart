import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// "Shared axis" page change for every pushNamed: the new screen slides in
/// a little from the side and fades in, while the old one slides the other
/// way and fades out. Set once in the theme, so every route uses it.
class SharedAxisTransitionsBuilder extends PageTransitionsBuilder {
  const SharedAxisTransitionsBuilder();

  /// How far a screen slides, as a share of its width.
  static const _shift = 0.12;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation, // this screen coming in (or going back out)
    Animation<double> secondaryAnimation, // a newer screen covering this one
    Widget child,
  ) {
    // Reduce motion (or battery saving): a plain fade.
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    // Forward means "from the end side": the right, or the left in Urdu.
    final side = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final enter = CurvedAnimation(parent: animation, curve: AppCurves.enter);
    final cover = CurvedAnimation(
      parent: secondaryAnimation,
      curve: AppCurves.enter,
    );
    return SlideTransition(
      position: Tween(
        begin: Offset(_shift * side, 0),
        end: Offset.zero,
      ).animate(enter),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween(
            begin: Offset.zero,
            end: Offset(-_shift * side, 0),
          ).animate(cover),
          child: FadeTransition(
            opacity: Tween(begin: 1.0, end: 0.0).animate(cover),
            child: child,
          ),
        ),
      ),
    );
  }
}
