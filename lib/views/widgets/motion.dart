import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';

/// Small reusable animations. Each one checks reduce motion (and battery
/// saving, which turns the same flag on) and then simply shows its child.
bool _still(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// Fades a list item in and slides it up a little, [index] steps after the
/// first one, so a list appears one row after another (a stagger).
/// It plays once, when the item is first built.
class StaggeredEntrance extends StatelessWidget {
  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  static const _step = Duration(milliseconds: 60); // between two rows
  static const _maxSteps = 8; // rows further down do not wait longer

  @override
  Widget build(BuildContext context) {
    if (_still(context)) return child;
    final wait = _step * math.min(index, _maxSteps);
    final total = wait + Timing.normal;
    // One animation for the whole time; the Interval keeps it at 0 while
    // this row waits for its turn.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(
        wait.inMilliseconds / total.inMilliseconds,
        1,
        curve: AppCurves.enter,
      ),
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * Space.xl),
          child: child,
        ),
      ),
    );
  }
}

/// Shrinks its child slightly while a finger is on it, like a real button
/// being pressed. A Listener only watches the touch, so taps still reach
/// the child.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child});

  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    // A long press can move the card (a new favourite goes to the top), so
    // the finger may lift after this widget has gone.
    if (mounted && down != _down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !_still(context) ? 0.97 : 1,
        duration: Timing.fast,
        curve: AppCurves.enter,
        child: widget.child,
      ),
    );
  }
}

/// Shakes its child from side to side once each time [count] goes up, for
/// example after a wrong password.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: Timing.slow,
  );

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count && !_still(context)) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shake,
      child: widget.child,
      builder: (context, child) {
        final t = _shake.value;
        // Three swings left and right that die away: sin for the swing,
        // (1 - t) to make it smaller each time.
        final dx = math.sin(t * math.pi * 6) * Space.md * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// Reveals a chart from left to right when it first appears, as if it were
/// being drawn. ClipRect cuts off everything right of the moving edge.
class DrawIn extends StatelessWidget {
  const DrawIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (_still(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Timing.slow * 2,
      curve: AppCurves.move,
      child: child,
      builder: (context, t, child) =>
          ClipRect(clipper: _RevealClipper(t), child: child),
    );
  }
}

/// Keeps the left part of the child, [share] of its width (0 to 1).
/// Time runs left to right on a chart, in Urdu too.
class _RevealClipper extends CustomClipper<Rect> {
  const _RevealClipper(this.share);

  final double share;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * share, size.height);

  @override
  bool shouldReclip(_RevealClipper old) => old.share != share;
}
