import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';
import '../../app/theme.dart';
import '../../l10n/translations.dart';

/// The user's picture inside a ring that fills up with XP, with the level on
/// a small gold badge. [progress] is how far into the level (0 to 1).
class XpAvatar extends StatelessWidget {
  const XpAvatar({
    super.key,
    required this.name,
    required this.level,
    required this.progress,
    this.picture,
    this.size = 64,
  });

  final String name; // its first letter is shown when there is no picture
  final int level;
  final double progress;
  final Uint8List? picture;
  final double size;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final ring = size / 16; // ring thickness
    return Semantics(
      label: context.tr('Level {0}', ['$level']),
      value: '${(progress * 100).round()}%',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // The ring fills from empty each time the menu opens.
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: still ? Duration.zero : Timing.slow * 2,
                  curve: AppCurves.enter,
                  builder: (context, shown, _) => CustomPaint(
                    painter: XpRingPainter(
                      shown,
                      track: context.colors.onSurface.withValues(alpha: 0.12),
                      start: context.colors.primary,
                      end: context.colors.secondary,
                      width: ring,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(ring * 2),
                child: CircleAvatar(
                  radius: size,
                  backgroundColor: context.colors.surfaceContainerHigh,
                  foregroundImage: picture == null
                      ? null
                      : MemoryImage(picture!),
                  child: Text(
                    name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                    style: TextStyle(
                      color:
                          context.colors.onSurface, // readable in both themes
                      fontSize: size / 3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              // The level, on the ring at the bottom end corner.
              PositionedDirectional(
                end: -Space.xs,
                bottom: -Space.xs,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.sm,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.secondary,
                    borderRadius: BorderRadius.circular(Radii.sm),
                  ),
                  child: Text(
                    '$level',
                    style: TextStyle(
                      color: context.colors.onSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A circle (the track) with an arc on top that runs clockwise from the top.
class XpRingPainter extends CustomPainter {
  const XpRingPainter(
    this.progress, {
    required this.track,
    required this.start,
    required this.end,
    required this.width,
  });

  final double progress;
  final Color track, start, end;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final area = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(area, paint..color = track);
    if (progress <= 0) return;
    // The colour turns from teal to gold along the arc.
    paint.shader = SweepGradient(
      endAngle: 2 * math.pi * progress,
      colors: [start, end],
      // The gradient starts at "3 o'clock"; turn it to start at the top.
      transform: const GradientRotation(-math.pi / 2),
    ).createShader(area);
    canvas.drawArc(area, -math.pi / 2, 2 * math.pi * progress, false, paint);
  }

  @override
  bool shouldRepaint(XpRingPainter old) =>
      old.progress != progress || old.track != track || old.start != start;
}
