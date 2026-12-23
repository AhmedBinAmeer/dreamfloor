import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';

import '../../app/theme.dart';

/// Tints its child teal or coral for a moment when [price] goes up or down.
class PriceFlash extends StatefulWidget {
  const PriceFlash({super.key, required this.price, required this.child});

  final double price;
  final Widget child;

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash> {
  Color _color = Colors.transparent;
  Timer? _timer;

  // Called when the parent rebuilds this widget with new values.
  @override
  void didUpdateWidget(PriceFlash old) {
    super.didUpdateWidget(old);
    if (widget.price == old.price) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _timer?.cancel();
      _color = Colors.transparent;
      return;
    }
    final up = widget.price > old.price;
    _color = (up ? context.colors.primary : context.colors.error).withValues(
      alpha: 0.3,
    );
    _timer?.cancel();
    _timer = Timer(Timing.slow, () {
      setState(() => _color = Colors.transparent);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flashing = _color != Colors.transparent;
    // AnimatedContainer fades from the old colour to the new one, and the
    // number grows a touch while it is lit.
    return AnimatedScale(
      scale: flashing ? 1.06 : 1,
      duration: Timing.fast,
      curve: AppCurves.enter,
      child: AnimatedContainer(
        duration: Timing.normal,
        curve: AppCurves.enter,
        padding: const EdgeInsets.symmetric(horizontal: Space.xs),
        decoration: BoxDecoration(
          color: _color,
          borderRadius: BorderRadius.circular(Space.sm),
        ),
        child: widget.child,
      ),
    );
  }
}
