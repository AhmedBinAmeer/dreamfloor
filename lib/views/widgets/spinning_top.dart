import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The logo spinning like a top: fast and wobbling at first, then upright
/// and still. [animation] runs from 0 to 1.
class SpinningTop extends StatelessWidget {
  const SpinningTop({super.key, required this.animation, this.size = 220});

  final Animation<double> animation;
  final double size;

  static const _turns = 4; // whole turns, so it ends facing the front

  @override
  Widget build(BuildContext context) {
    // AnimatedBuilder rebuilds only the transforms on each frame; the image
    // is passed in as `child` and built once.
    return AnimatedBuilder(
      animation: animation,
      child: Image.asset(
        'assets/images/logo_icon.png',
        width: size,
        height: size,
      ),
      builder: (context, child) {
        final t = animation.value;
        // easeOut: the spin is quick at the start and slows down.
        final spin = Curves.easeOutCubic.transform(t) * _turns * 2 * math.pi;
        // A side-to-side lean that dies away as t reaches 1.
        final wobble = math.sin(t * math.pi * 6) * 0.2 * (1 - t);
        return Transform.rotate(
          angle: wobble,
          alignment: const Alignment(0, 0.85), // leans about the tip
          child: Transform(
            alignment: Alignment.center,
            // Turning about the vertical axis; entry (3,2) adds perspective.
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(spin),
            child: child,
          ),
        );
      },
    );
  }
}
