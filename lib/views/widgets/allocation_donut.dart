import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';

/// A doughnut chart drawn with a CustomPainter. When it appears it sweeps
/// round from the top, like a clock hand painting each slice in turn.
class AllocationDonut extends StatelessWidget {
  const AllocationDonut({super.key, required this.slices, this.size = 200});

  final List<(double value, Color colour)> slices;
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: still ? Duration.zero : Timing.slow * 2,
        curve: AppCurves.move,
        builder: (context, sweep, _) =>
            CustomPaint(painter: DonutPainter(slices, sweep)),
      ),
    );
  }
}

class DonutPainter extends CustomPainter {
  const DonutPainter(this.slices, this.sweep);

  final List<(double, Color)> slices;
  final double sweep; // how much of the circle is drawn so far (0 to 1)

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.fold(0.0, (sum, s) => sum + s.$1);
    if (total <= 0) return;
    final thickness = size.width * 0.22;
    final area = (Offset.zero & size).deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;
    final end = 2 * math.pi * sweep; // stop drawing here
    var start = 0.0; // from the top, clockwise
    for (final (value, colour) in slices) {
      final angle = 2 * math.pi * value / total;
      final shown = math.min(angle, end - start);
      if (shown <= 0) break;
      canvas.drawArc(
        area,
        start - math.pi / 2,
        shown,
        false,
        paint..color = colour,
      );
      start += angle;
    }
  }

  @override
  bool shouldRepaint(DonutPainter old) =>
      old.sweep != sweep || old.slices != slices;
}
