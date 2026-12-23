import '../../l10n/translations.dart';

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// A tiny line chart with no axes: the last day's trend at a glance.
/// Drawn with a CustomPainter, which is lighter than a full chart per card.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, this.height = 20});

  final List<double> values; // oldest first
  final double height;

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return SizedBox(height: height);
    final isUp = values.last >= values.first;
    // A screen reader cannot see the line, so say what it shows.
    return Directionality(
      // Time runs left to right on a chart, in Urdu too.
      textDirection: TextDirection.ltr,
      child: Semantics(
        label: context.tr(isUp ? '24 hour trend up' : '24 hour trend down'),
        child: CustomPaint(
          size: Size(double.infinity, height),
          painter: _LinePainter(
            values,
            isUp ? context.colors.primary : context.colors.error,
          ),
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.values, this.colour);

  final List<double> values;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    var low = values.first;
    var high = values.first;
    for (final value in values) {
      if (value < low) low = value;
      if (value > high) high = value;
    }
    final range = high - low;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      // y grows downwards on a screen, so a high price gets a small y.
      final y = range == 0
          ? size.height / 2
          : size.height * (1 - (values[i] - low) / range);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    // The area under the line, fading to nothing at the bottom.
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colour.withValues(alpha: 0.28), colour.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values || old.colour != colour;
}
