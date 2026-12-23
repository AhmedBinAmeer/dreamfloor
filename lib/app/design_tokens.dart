/// The Phase 3 design values in one place, so widgets have no "magic numbers".
library;

import 'package:flutter/animation.dart';

/// Gaps and padding.
class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

/// Corner rounding.
class Radii {
  static const sm = 12.0;
  static const md = 20.0;
  static const lg = 28.0;
}

/// How long animations take. (Flutter already has a class called Durations.)
class Timing {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 300);
  static const slow = Duration(milliseconds: 600);
  static const loaderLoop = Duration(milliseconds: 1200);
  static const splash = Duration(milliseconds: 2200);
  static const splashStill = Duration(milliseconds: 600); // reduce motion
  static const backgroundDrift = Duration(seconds: 24);
}

/// The two curves used almost everywhere.
class AppCurves {
  static const enter = Curves.easeOutCubic;
  static const move = Curves.easeInOutCubic;
}

/// The frosted-glass look.
class GlassStyle {
  static const blur = 20.0; // blur sigma
  static const darkFill = 0.08; // white over a dark background
  static const lightFill = 0.55; // "frosted white" for the light theme
  static const solidFill = 0.92; // no blur: battery saving
  static const borderTop = 0.18; // border opacity, top left
  static const borderBottom = 0.04; // bottom right
  static const borderWidth = 1.0;
  static const glow = 0.18;
  static const glowRadius = 24.0;
}
