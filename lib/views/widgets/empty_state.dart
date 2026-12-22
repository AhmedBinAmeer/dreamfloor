import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// What a list shows while it has nothing in it: a small picture and a hint.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon; // says what is missing
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Decoration only, so screen readers skip it.
          ExcludeSemantics(
            child: SizedBox(
              width: 140,
              height: 96,
              // Stack puts the icon on top of the painted background.
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _DreamPainter(
                        context.colors.primary,
                        context.colors.secondary,
                      ),
                    ),
                  ),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: context.colors.surfaceContainerHigh,
                    child: Icon(icon, color: context.colors.onSurface),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Faded candles and a dashed orbit, like the logo.
class _DreamPainter extends CustomPainter {
  _DreamPainter(this.teal, this.gold);

  final Color teal;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    // x position, candle height (both as a fraction of the space), colour.
    final candles = [
      (0.08, 0.35, gold),
      (0.22, 0.60, teal),
      (0.78, 0.55, teal),
      (0.92, 0.30, gold),
    ];
    for (final (x, height, colour) in candles) {
      final centre = Offset(size.width * x, size.height / 2);
      final paint = Paint()..color = colour.withValues(alpha: 0.45);
      canvas.drawRect(
        Rect.fromCenter(
          center: centre,
          width: 2,
          height: size.height * (height + 0.25),
        ),
        paint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: centre,
            width: 10,
            height: size.height * height,
          ),
          const Radius.circular(3),
        ),
        paint,
      );
    }

    // A dashed ellipse: short arcs with gaps between them.
    final orbit = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * 0.75,
      height: size.height * 0.45,
    );
    final line = Paint()
      ..color = gold.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const dashes = 24;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        orbit,
        i * 2 * math.pi / dashes,
        math.pi / dashes,
        false,
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_DreamPainter old) => old.teal != teal || old.gold != gold;
}
