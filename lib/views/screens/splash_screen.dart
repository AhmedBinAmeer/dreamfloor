import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/design_tokens.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../l10n/translations.dart';
import '../../viewmodels/settings_view_model.dart';
import '../widgets/logo_art.dart';
import '../widgets/wordmark.dart';

/// First screen: the logo is built up candle by candle, spins once and the
/// name appears. A tap skips it.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

/// The part of the splash between [from] and [to] milliseconds, as 0 to 1.
Interval _ms(int from, int to, [Curve curve = AppCurves.enter]) {
  final total = Timing.splash.inMilliseconds;
  return Interval(from / total, to / total, curve: curve);
}

// SingleTickerProviderStateMixin gives the AnimationController its "vsync":
// a signal for each screen refresh.
class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // One controller drives every step; each step has its own Interval.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: Timing.splash,
  );
  Timer? _still; // used instead of the animation with reduce motion
  bool _left = false;

  @override
  void initState() {
    super.initState(); // initState runs once, when the screen is created
    _start();
  }

  @override
  void dispose() {
    _still?.cancel();
    _intro.dispose(); // controllers must be released
    super.dispose();
  }

  Future<void> _start() async {
    // A slow phone can take seconds to draw the first frame, so wait until the
    // splash is really on screen. The timeout is a safety net.
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    if (!mounted || _left) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1; // show the finished logo at once
      _still = Timer(Timing.splashStill, _leave);
    } else {
      _intro.forward().whenComplete(_leave);
    }
  }

  void _leave() {
    // The tap and the end of the animation must not both navigate.
    if (_left || !mounted) return;
    _left = true;
    // The introduction is shown only until it has been finished once.
    final seen = context.read<SettingsViewModel>().onboardingDone;
    // "Replacement" removes the splash, so Back does not return to it.
    Navigator.pushReplacement(
      context,
      AppRoutes.fadeThrough(
        context,
        seen ? AppRoutes.home : AppRoutes.onboarding,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = CurvedAnimation(parent: _intro, curve: _ms(1700, 2200));
    return Scaffold(
      // Always dark: the logo colours are made for a dark background.
      backgroundColor: AppColors.midnight,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque, // empty space can be tapped too
        onTap: _leave,
        // Stack draws its children on top of each other.
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Layer 1: the logo and the name, centred.
            Center(
              child: Semantics(
                label: context.tr('Dreamfloor logo'),
                image: true,
                child: ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _SpinningLogo(_intro),
                        const SizedBox(height: Space.lg),
                        // The name fades in while its letters close up.
                        FadeTransition(
                          opacity: name,
                          child: AnimatedBuilder(
                            animation: name,
                            builder: (context, _) => Wordmark(
                              fontSize: 40,
                              letterSpacing: lerpDouble(8, 0, name.value)!,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Layer 2: the tagline, pinned near the bottom.
            Positioned(
              left: Space.xl,
              right: Space.xl,
              bottom: Space.xxl + Space.lg,
              child: FadeTransition(
                opacity: name,
                child: Text(
                  context.tr('Trade in the dream. Win in reality.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.mutedText),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpinningLogo extends StatelessWidget {
  const _SpinningLogo(this.intro);

  final Animation<double> intro;

  @override
  Widget build(BuildContext context) {
    final turn = CurvedAnimation(
      parent: intro,
      curve: _ms(1200, 1800, AppCurves.move),
    );
    // The painting is passed as `child`, so turning does not rebuild it.
    return AnimatedBuilder(
      animation: turn,
      builder: (context, child) => Transform(
        alignment: Alignment.center,
        // One turn about the vertical axis; entry (3,2) adds perspective.
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateY(turn.value * 2 * math.pi),
        child: child,
      ),
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size.square(220),
          painter: _SplashPainter(intro),
        ),
      ),
    );
  }
}

class _SplashPainter extends CustomPainter {
  _SplashPainter(this.intro) : super(repaint: intro);

  final Animation<double> intro;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / LogoArt.size);
    final t = intro.value;

    // Candles rise from the baseline, one every 60 ms.
    for (var i = 0; i < 9; i++) {
      final rise = _ms(60 * i, 60 * i + 360).transform(t);
      if (rise == 0) continue;
      LogoArt.paintCandle(
        canvas,
        i,
        LogoArt.goldCandles.contains(i)
            ? AppColors.profitGold
            : AppColors.neonTeal,
        height: rise,
        anchor: LogoArt.baseline,
      );
    }

    // Then the stem grows, and the dot appears on top of it.
    final grow = _ms(800, 1050).transform(t);
    LogoArt.paintStem(canvas, AppColors.neonTeal, grow: grow);
    final dot = _ms(1050, 1200, Curves.easeOutBack).transform(t);
    if (dot > 0) {
      canvas.drawCircle(
        LogoArt.dot,
        LogoArt.dotRadius * 2 * dot,
        Paint()
          ..color = AppColors.neonTeal.withValues(alpha: 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      canvas.drawCircle(
        LogoArt.dot,
        LogoArt.dotRadius * dot,
        Paint()..color = AppColors.neonTeal,
      );
    }
    // The shadow the top stands on.
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(LogoArt.centreX, 681),
        width: 180 * grow,
        height: 24 * grow,
      ),
      Paint()..color = AppColors.neonTeal.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(_SplashPainter old) => false; // `repaint` handles ticks
}
