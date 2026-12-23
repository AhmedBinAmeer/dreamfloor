import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';
import '../../app/theme.dart';

/// The slow "dream" backdrop: a gradient with two soft glows drifting over it.
/// With reduce motion or battery saving on, it is drawn once and stays still.
class DreamBackground extends StatefulWidget {
  const DreamBackground({super.key, required this.child});

  final Widget child;

  @override
  State<DreamBackground> createState() => _DreamBackgroundState();
}

class _DreamBackgroundState extends State<DreamBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: Timing.backgroundDrift,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Called again whenever the reduce-motion setting changes.
    if (MediaQuery.disableAnimationsOf(context)) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      // Taken from the clock, so a new screen's glows are where the old
      // screen's were and do not jump.
      final period = Timing.backgroundDrift.inMilliseconds;
      _drift.value = DateTime.now().millisecondsSinceEpoch % period / period;
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Its own layer: repainting it does not repaint the screen above.
        RepaintBoundary(
          child: CustomPaint(
            painter: _BackgroundPainter(
              _drift,
              top: context.colors.surface,
              bottom: dark
                  ? AppColors.dreamPurple
                  : context.colors.surfaceContainer,
              teal: context.colors.primary.withValues(alpha: dark ? 0.16 : 0.1),
              gold: context.colors.secondary.withValues(
                alpha: dark ? 0.12 : 0.1,
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  _BackgroundPainter(
    this.drift, {
    required this.top,
    required this.bottom,
    required this.teal,
    required this.gold,
  }) : super(repaint: drift); // repaint each tick without rebuilding widgets

  final Animation<double> drift;
  final Color top, bottom, teal, gold;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(all),
    );
    final angle = drift.value * 2 * math.pi;
    // Each glow circles slowly; a radial gradient is soft without a blur.
    void glow(Color color, double x, double y, double phase) {
      final centre = Offset(
        size.width * (x + 0.18 * math.cos(angle + phase)),
        size.height * (y + 0.08 * math.sin(angle + phase)),
      );
      final area = Rect.fromCircle(center: centre, radius: size.width * 0.75);
      canvas.drawRect(
        all,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(area),
      );
    }

    glow(teal, 0.2, 0.25, 0);
    glow(gold, 0.85, 0.75, math.pi);
  }

  @override
  bool shouldRepaint(_BackgroundPainter old) =>
      old.top != top || old.bottom != bottom;
}
