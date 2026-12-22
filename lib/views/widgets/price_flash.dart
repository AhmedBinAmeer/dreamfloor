import 'dart:async';

import 'package:flutter/material.dart';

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
    _timer = Timer(const Duration(milliseconds: 500), () {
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
    // AnimatedContainer fades from the old colour to the new one.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: _color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: widget.child,
    );
  }
}
