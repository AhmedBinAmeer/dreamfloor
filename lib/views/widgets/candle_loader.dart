import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';
import '../../app/theme.dart';
import '../../l10n/translations.dart';
import 'logo_art.dart';

/// How strongly candle [index] (0 to 8) is pulsing at [t] (0 to 1) of the
/// loop. Each candle starts 0.075 (90 ms) after the one on its left and pulses
/// for 0.4 (480 ms), so a wave travels from left to right.
double candlePulse(int index, double t) {
  final start = index * 0.075;
  final own = Interval(start, math.min(start + 0.4, 1)).transform(t);
  // Half a sine wave: up, then down again.
  return math.max(0, math.sin(own * math.pi));
}

/// The loading animation: the logo's candles lighting up in a wave.
class CandleLoader extends StatefulWidget {
  /// Inside buttons and list tiles.
  const CandleLoader.badge({super.key, this.color}) : size = 22;

  /// Inside cards and pages.
  const CandleLoader.medium({super.key, this.color}) : size = 48;

  /// A whole screen.
  const CandleLoader.large({super.key, this.color}) : size = 120;

  final double size;
  final Color? color; // one colour for all, e.g. on a filled button

  @override
  State<CandleLoader> createState() => _CandleLoaderState();
}

class _CandleLoaderState extends State<CandleLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: Timing.loaderLoop,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.tr('Loading'),
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _LoaderPainter(
            _loop,
            teal: widget.color ?? context.colors.primary,
            gold: widget.color ?? context.colors.secondary,
            still: MediaQuery.disableAnimationsOf(context),
          ),
        ),
      ),
    );
  }
}

class _LoaderPainter extends CustomPainter {
  _LoaderPainter(
    this.loop, {
    required this.teal,
    required this.gold,
    required this.still,
  }) : super(repaint: loop);

  final Animation<double> loop;
  final Color teal, gold;
  final bool still; // every candle fully lit

  @override
  void paint(Canvas canvas, Size size) {
    // Nine candles cannot be told apart when tiny: draw every other one,
    // thicker, which keeps the diamond shape.
    final small = size.width < 32;
    final widen = small ? 2.2 : 1.0;
    // Fit the part of the logo from y = 14 to 694 into the square.
    const view = 680.0;
    canvas.scale(size.width / view);
    canvas.translate(view / 2 - LogoArt.centreX, -14);

    final t = loop.value;
    for (var i = 0; i < 9; i += small ? 2 : 1) {
      final pulse = still ? 0.0 : candlePulse(i, t);
      final color = LogoArt.goldCandles.contains(i) ? gold : teal;
      final opacity = still ? 1.0 : 0.35 + 0.65 * pulse;
      if (i == LogoArt.middle) {
        LogoArt.paintStem(canvas, color, widen: widen);
      }
      LogoArt.paintCandle(
        canvas,
        i,
        color.withValues(alpha: opacity),
        height: 1 + 0.08 * pulse,
        widen: widen,
      );
    }

    // The dot's glow peaks half way, when the wave reaches the middle.
    final glow = still ? 1.0 : math.sin(t * math.pi);
    canvas.drawCircle(
      LogoArt.dot,
      LogoArt.dotRadius * 3 * widen,
      Paint()
        ..color = teal.withValues(alpha: 0.45 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawCircle(
      LogoArt.dot,
      LogoArt.dotRadius * widen,
      Paint()..color = teal,
    );
  }

  @override
  bool shouldRepaint(_LoaderPainter old) =>
      old.teal != teal || old.gold != gold || old.still != still;
}
