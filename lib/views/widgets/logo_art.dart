import 'dart:ui';

/// The logo's shapes, measured on the 720 x 720 logo image, so the loader and
/// the splash can draw and animate each part with a CustomPainter.
class LogoArt {
  static const size = 720.0;
  static const centreX = 360.0;
  static const spacing = 54.0; // between two candles
  static const bodyWidth = 37.0;
  static const wickWidth = 10.0;
  static const baseline = 596.0; // the lowest candle wick

  /// Candle 4 is the middle one, on the stem of the spinning top.
  static const middle = 4;
  static const goldCandles = {0, 2, 6};

  // Body and wick (top, bottom), by distance from the middle candle.
  static const _bodies = [
    (226.0, 568.0),
    (229.0, 562.0),
    (238.0, 493.0),
    (253.0, 421.0),
    (280.0, 352.0),
  ];
  static const _wicks = [
    (196.0, 595.0),
    (196.0, 595.0),
    (205.0, 526.0),
    (220.0, 454.0),
    (247.0, 385.0),
  ];

  static const stemTop = 40.0;
  static const stemBottom = 668.0;
  static const dotRadius = 12.0;
  static const dot = Offset(centreX, stemTop);

  /// Draws candle [index] (0 to 8). [height] stretches it about its middle
  /// (or about [anchor]) and [widen] thickens it for very small sizes.
  static void paintCandle(
    Canvas canvas,
    int index,
    Color color, {
    double height = 1,
    double widen = 1,
    double? anchor,
  }) {
    final step = (index - middle).abs();
    final x = centreX + (index - middle) * spacing;
    final paint = Paint()..color = color;
    void bar((double, double) ends, double width) {
      final (top, bottom) = ends;
      final from = anchor ?? (top + bottom) / 2;
      canvas.drawRRect(
        RRect.fromLTRBR(
          x - width / 2,
          from + (top - from) * height,
          x + width / 2,
          from + (bottom - from) * height,
          const Radius.circular(8),
        ),
        paint,
      );
    }

    bar(_wicks[step], wickWidth * widen);
    bar(_bodies[step], bodyWidth * widen);
  }

  /// The stem and its dot. [grow] (0 to 1) draws it from the bottom up.
  static void paintStem(
    Canvas canvas,
    Color color, {
    double grow = 1,
    double widen = 1,
  }) {
    if (grow <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = wickWidth * widen
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      const Offset(centreX, stemBottom),
      Offset(centreX, stemBottom - (stemBottom - stemTop) * grow),
      paint,
    );
  }
}
