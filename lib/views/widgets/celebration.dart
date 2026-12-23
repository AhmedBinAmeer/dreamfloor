import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';
import '../../app/theme.dart';
import 'glass.dart';

/// Plays a short celebration on top of every screen and removes itself:
/// a glass circle whose ring draws, then a check mark (an order filled) or a
/// number (a new level), and a burst of tiny candles. Touches pass through.
/// With reduce motion it does nothing: the SnackBar already says it.
void celebrate(BuildContext context, {String? level}) {
  if (MediaQuery.disableAnimationsOf(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) =>
        Celebration(level: level, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class Celebration extends StatefulWidget {
  const Celebration({super.key, this.level, required this.onDone});

  final String? level; // null: an order filled
  final VoidCallback onDone;

  @override
  State<Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<Celebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    _play.forward().whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // In at the start, out at the end.
    final fade = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 15),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 65),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 20),
    ]).animate(_play);
    return IgnorePointer(
      child: Center(
        child: FadeTransition(
          opacity: fade,
          child: SizedBox.square(
            dimension: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // The burst is drawn behind the circle.
                Positioned.fill(
                  child: CustomPaint(
                    painter: CandleBurstPainter(
                      _play,
                      teal: context.colors.primary,
                      gold: context.colors.secondary,
                    ),
                  ),
                ),
                SizedBox.square(
                  dimension: 96,
                  child: GlassSurface(
                    borderRadius: BorderRadius.circular(48),
                    child: CustomPaint(
                      painter: CheckPainter(
                        _play,
                        context.colors.primary,
                        drawCheck: widget.level == null,
                      ),
                      child: widget.level == null
                          ? null
                          : Center(
                              child: FadeTransition(
                                opacity: CurvedAnimation(
                                  parent: _play,
                                  curve: const Interval(0.3, 0.5),
                                ),
                                child: Text(
                                  widget.level!,
                                  style: TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w600,
                                    color: context.colors.secondary,
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The ring draws itself (0 to 0.3 of the time), then the check mark
/// (0.3 to 0.55), as if one line turned into the other.
class CheckPainter extends CustomPainter {
  CheckPainter(this.play, this.colour, {this.drawCheck = true})
    : super(repaint: play);

  final Animation<double> play;
  final Color colour;
  final bool drawCheck;

  @override
  void paint(Canvas canvas, Size size) {
    final t = play.value;
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width / 16
      ..strokeCap = StrokeCap.round;
    final ring = const Interval(0, 0.3, curve: AppCurves.move).transform(t);
    canvas.drawArc(
      (Offset.zero & size).deflate(size.width / 8),
      -math.pi / 2,
      2 * math.pi * ring,
      false,
      paint,
    );
    if (!drawCheck) return;
    final tick = const Interval(0.3, 0.55, curve: AppCurves.enter).transform(t);
    if (tick == 0) return;
    final w = size.width, h = size.height;
    final check = Path()
      ..moveTo(w * 0.3, h * 0.52)
      ..lineTo(w * 0.45, h * 0.66)
      ..lineTo(w * 0.72, h * 0.38);
    // extractPath gives the first part of the path: the check "draws".
    for (final metric in check.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * tick), paint);
    }
  }

  @override
  bool shouldRepaint(CheckPainter old) => old.colour != colour;
}

/// Twelve tiny candles flying out from the middle and fading, from 0.35 of
/// the time to the end. Their directions are fixed, so it looks the same
/// every time.
class CandleBurstPainter extends CustomPainter {
  CandleBurstPainter(this.play, {required this.teal, required this.gold})
    : super(repaint: play);

  final Animation<double> play;
  final Color teal, gold;

  static const _count = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final t = const Interval(
      0.35,
      1,
      curve: AppCurves.enter,
    ).transform(play.value);
    if (t == 0 || t == 1) return;
    final centre = size.center(Offset.zero);
    for (var i = 0; i < _count; i++) {
      final angle = 2 * math.pi * i / _count;
      // Odd candles fly a little further, so the ring is not too even.
      final distance = size.width * (0.28 + 0.16 * t + (i.isOdd ? 0.06 : 0));
      final at = centre + Offset(math.cos(angle), math.sin(angle)) * distance;
      final paint = Paint()
        ..color = (i % 3 == 0 ? gold : teal).withValues(alpha: 1 - t);
      canvas.drawLine(
        at.translate(0, -7),
        at.translate(0, 7),
        Paint()
          ..color = paint.color
          ..strokeWidth = 1.5,
      ); // the wick
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: at, width: 6, height: 9),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CandleBurstPainter old) =>
      old.teal != teal || old.gold != gold;
}

/// Wraps the home screen: when the user reaches a new level (from a trade,
/// a backtest or a quiz), plays the celebration with the new level number.
class LevelUpListener extends StatefulWidget {
  const LevelUpListener({
    super.key,
    required this.levelUps,
    required this.level,
    required this.child,
  });

  final int levelUps; // goes up by one with each new level
  final int level;
  final Widget child;

  @override
  State<LevelUpListener> createState() => _LevelUpListenerState();
}

class _LevelUpListenerState extends State<LevelUpListener> {
  @override
  void didUpdateWidget(LevelUpListener old) {
    super.didUpdateWidget(old);
    if (widget.levelUps > old.levelUps) {
      // Not during a build: wait for this frame to finish.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) celebrate(context, level: '${widget.level}');
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
