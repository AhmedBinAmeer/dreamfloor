import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';

/// First screen: shows the logo for two seconds, then opens the home screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState(); // initState runs once, when the screen is created
    _openHome();
  }

  Future<void> _openHome() async {
    // await pauses this function without freezing the UI.
    // A slow phone can take seconds to draw the first frame, so wait until the
    // splash is really on screen before counting. The timeout is a safety net.
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    await Future.delayed(const Duration(seconds: 2));
    // The widget may have been removed while we were waiting.
    if (!mounted) return;
    // "Replacement" removes the splash, so Back does not return to it.
    Navigator.pushReplacementNamed(context, AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Stack draws its children on top of each other.
      body: Stack(
        children: [
          // Layer 1: the logo, centred. Its background is also midnight.
          Center(
            child: Image.asset(
              'assets/images/logo_primary.png',
              width: 360,
              semanticLabel: 'Dreamfloor logo',
            ),
          ),
          // Layer 2: the tagline, pinned near the bottom.
          const Positioned(
            left: 24,
            right: 24,
            bottom: 48,
            child: Text(
              'Trade in the dream. Win in reality.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.mutedText),
            ),
          ),
        ],
      ),
    );
  }
}
