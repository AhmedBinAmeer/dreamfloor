import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// What a list shows while it has nothing in it: candles floating around the
/// icon, and a hint.
class EmptyState extends StatefulWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon; // says what is missing
  final String message;

  @override
  State<EmptyState> createState() => _EmptyStateState();
}

class _EmptyStateState extends State<EmptyState>
    with SingleTickerProviderStateMixin {
  // One slow loop; each candle bobs on its own part of it (a phase).
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat();
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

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
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _DreamPainter(
                          _float,
                          context.colors.primary,
                          context.colors.secondary,
                        ),
                      ),
                    ),
                  ),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: context.colors.surfaceContainerHigh,
                    child: Icon(widget.icon, color: context.colors.onSurface),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.message,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Faded candles that float up and down, and a dashed orbit that turns
/// slowly, like the logo.
class _DreamPainter extends CustomPainter {
  _DreamPainter(this.float, this.teal, this.gold) : super(repaint: float);

  final Animation<double> float; // 0 to 1, repeating
  final Color teal;
  final Color gold;

  @override
  void paint(Canvas canvas, Size size) {
    final turn = float.value * 2 * math.pi;
    // x position, candle height (both as a fraction of the space), colour,
    // and where in the loop it is highest.
    final candles = [
      (0.08, 0.35, gold, 0.0),
      (0.22, 0.60, teal, 1.5),
      (0.78, 0.55, teal, 3.0),
      (0.92, 0.30, gold, 4.5),
    ];
    for (final (x, height, colour, phase) in candles) {
      // Up and down by a tenth of the height, each at its own time.
      final bob = math.sin(turn + phase) * size.height * 0.1;
      final centre = Offset(size.width * x, size.height / 2 + bob);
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

    // A dashed ellipse: short arcs with gaps between them, turning slowly.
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
        i * 2 * math.pi / dashes + turn / dashes,
        math.pi / dashes,
        false,
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_DreamPainter old) => old.teal != teal || old.gold != gold;
}
