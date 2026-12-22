import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/routes.dart';
import '../../viewmodels/settings_view_model.dart';
import '../../app/theme.dart';
import '../widgets/spinning_top.dart';
import '../widgets/wordmark.dart';

/// First screen: the logo spins and settles, then the home screen opens.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

// SingleTickerProviderStateMixin gives the AnimationController its "vsync":
// a signal for each screen refresh.
class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void initState() {
    super.initState(); // initState runs once, when the screen is created
    _openHome();
  }

  @override
  void dispose() {
    _spin.dispose(); // controllers must be released
    super.dispose();
  }

  Future<void> _openHome() async {
    // await pauses this function without freezing the UI.
    // A slow phone can take seconds to draw the first frame, so wait until the
    // splash is really on screen before counting. The timeout is a safety net.
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _spin.value = 1; // show the settled logo at once
    } else {
      _spin.forward();
    }
    await Future.delayed(const Duration(seconds: 2));
    // The widget may have been removed while we were waiting.
    if (!mounted) return;
    // "Replacement" removes the splash, so Back does not return to it.
    // The introduction is shown only until it has been finished once.
    final seen = context.read<SettingsViewModel>().onboardingDone;
    Navigator.pushReplacementNamed(
      context,
      seen ? AppRoutes.home : AppRoutes.onboarding,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Always dark: the logo colours are made for a dark background.
      backgroundColor: AppColors.midnight,
      // Stack draws its children on top of each other.
      body: Stack(
        children: [
          // Layer 1: the spinning logo and the name, centred.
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
                      SpinningTop(animation: _spin),
                      const SizedBox(height: 16),
                      // The name fades in as the top settles.
                      FadeTransition(
                        opacity: CurvedAnimation(
                          parent: _spin,
                          curve: const Interval(0.5, 1),
                        ),
                        child: const Wordmark(fontSize: 40),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Layer 2: the tagline, pinned near the bottom.
          Positioned(
            left: 24,
            right: 24,
            bottom: 48,
            child: Text(
              context.tr('Trade in the dream. Win in reality.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedText),
            ),
          ),
        ],
      ),
    );
  }
}
